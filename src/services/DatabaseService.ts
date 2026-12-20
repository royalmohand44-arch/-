import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { useCallback, useSyncExternalStore } from "react";
import { Storage } from "./Storage";

const SUPABASE_URL = process.env.EXPO_PUBLIC_SUPABASE_URL || "https://iszalbrvdiykfyyugrgm.supabase.co";
const SUPABASE_ANON_KEY =
  process.env.EXPO_PUBLIC_SUPABASE_ANON_KEY ||
  "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlzemFsYnJ2ZGl5a2Z5eXVncmdtIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY2NTM3NzEsImV4cCI6MjExMjIyOTc3MX0.sN04YltlcoJ5QJUHJNQyOZPp5OZjzGlX95th3QTx3D0";

export const supabase: SupabaseClient = createClient(
  SUPABASE_URL,
  SUPABASE_ANON_KEY,
  {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: false,
    },
  },
);

export const SYNC_TABLES = [
  "profiles",
  "bookmarks",
  "reading_progress",
  "favorite_verses",
  "favorite_hadiths",
  "favorite_surahs",
  "user_preferences",
  "adhkar_progress",
  "khatma_progress",
  "personal_notes",
  "hifz_progress",
  "playlists",
  "daily_activity",
  "notifications",
] as const;

export type SyncTable = (typeof SYNC_TABLES)[number];

export interface PersonalNote {
  id: string;
  targetType: "verse" | "hadith" | "general";
  label: string;
  excerpt: string;
  note: string;
  route: string;
  updatedAt: string;
}

export interface KhatmaState {
  active: boolean;
  days: number;
  startDate: string;
  completedPages: number[];
  dailyTarget: number;
}

export interface HifzEntry {
  status: "new" | "learning" | "memorized" | "review";
  reviews: number;
  lastReviewed?: string;
}

export interface AudioPlaylist {
  id: string;
  name: string;
  reciterId: string;
  items: { surahId: number; name: string }[];
  createdAt: string;
}

let state: Record<string, any> = {};
let owner = "guest";
let hydrated = false;
const listeners = new Set<() => void>();

function notify() {
  listeners.forEach((fn) => fn());
}

export function toast(text: string) {
  listeners.forEach((fn) => {
    (fn as any).__taaaToast?.(text);
  });
  // Fallback: also expose via the shared emitter used by the toast host
  toastEmitter.emit(text);
}

type ToastListener = (text: string) => void;
const toastListeners = new Set<ToastListener>();
export const toastEmitter = {
  on(fn: ToastListener) {
    toastListeners.add(fn);
    return () => toastListeners.delete(fn);
  },
  emit(text: string) {
    toastListeners.forEach((fn) => fn(text));
  },
};

export function useToastHost() {
  return useCallback((text: string) => toastEmitter.emit(text), []);
}

export function useStore() {
  return useSyncExternalStore(
    (fn) => {
      listeners.add(fn);
      return () => {
        listeners.delete(fn);
      };
    },
    () => ({ ...state, _hydrated: hydrated }),
  );
}

export const DatabaseService = {
  client: supabase,
  tables: SYNC_TABLES,
  getOwner: () => owner,
  getState: () => state,
  isHydrated: () => hydrated,

  async init() {
    try {
      const session = await supabase.auth.getSession().catch(() => null);
      owner = session?.data.session?.user.id || "guest";
    } catch {
      owner = "guest";
    }
    state = (await Storage.getJson<Record<string, any>>("taaa-store:" + owner)) || {};
    hydrated = true;
    notify();
  },

  async switchOwner(nextOwner: string, seedFromGuest = false) {
    const prevGuest = owner === "guest" ? { ...state } : null;
    owner = nextOwner || "guest";
    const loaded = (await Storage.getJson<Record<string, any>>("taaa-store:" + owner)) || {};
    if (
      seedFromGuest &&
      prevGuest &&
      Object.keys(prevGuest).length > 0 &&
      Object.keys(loaded).length === 0
    ) {
      state = prevGuest;
      await Storage.setJson("taaa-store:" + owner, state);
    } else {
      state = loaded;
    }
    notify();
  },

  put(key: string, value: any) {
    state = { ...state, [key]: value };
    notify();
    void Storage.setJson("taaa-store:" + owner, state);
  },

  merge(partial: Record<string, any>) {
    state = { ...state, ...partial };
    notify();
    void Storage.setJson("taaa-store:" + owner, state);
  },

  async sync(download: boolean) {
    if (owner === "guest") return;
    const snapshot = { ...state };
    for (const t of SYNC_TABLES) {
      if (download) {
        const { data, error } = await supabase
          .from(t)
          .select("payload")
          .eq("user_id", owner)
          .maybeSingle();
        if (error) throw error;
        if (data?.payload !== undefined) snapshot[t] = data.payload;
      } else if (state[t] != null) {
        const { error } = await supabase.from(t).upsert({
          user_id: owner,
          payload: state[t],
          updated_at: new Date().toISOString(),
        });
        if (error) throw error;
      }
    }
    if (download) {
      state = snapshot;
      notify();
      await Storage.setJson("taaa-store:" + owner, state);
    }
  },

  exportJson(): string {
    const exported = {
      app: "MR1 طاعة | TAA'A",
      version: 2,
      exportedAt: new Date().toISOString(),
      data: Object.fromEntries(
        SYNC_TABLES.filter((k) => state[k] != null).map((k) => [k, state[k]]),
      ),
    };
    return JSON.stringify(exported, null, 2);
  },

  exportMarkdown(): string {
    const lines: string[] = [
      `# تصدير بيانات MR1 طاعة | TAA'A`,
      `تاريخ التصدير: ${new Date().toLocaleString("ar-EG")}`,
      "",
    ];
    const section = (title: string, items: Record<string, any>) => {
      const entries = Object.values(items || {});
      if (!entries.length) return;
      lines.push(`## ${title} (${entries.length})`, "");
      entries.forEach((it: any) => {
        if (it?.note) {
          lines.push(`### ${it.label}`, `> ${it.excerpt}`, "", it.note, "");
        } else {
          lines.push(`- **${it.label}**: ${it.text}`);
        }
      });
      lines.push("");
    };
    section("علامات القراءة", state.bookmarks);
    section("الآيات المفضلة", state.favorite_verses);
    section("الأحاديث المفضلة", state.favorite_hadiths);
    section("الملاحظات الشخصية", state.personal_notes);
    return lines.join("\n");
  },

  importJson(raw: string): number {
    const parsed = JSON.parse(raw);
    const payload = parsed?.data ?? parsed;
    if (!payload || typeof payload !== "object") {
      throw new Error("ملف غير صالح");
    }
    let count = 0;
    const next = { ...state };
    for (const k of SYNC_TABLES) {
      if (payload[k] !== undefined) {
        next[k] = payload[k];
        count++;
      }
    }
    if (!count) throw new Error("لا توجد بيانات متوافقة في الملف");
    state = next;
    notify();
    void Storage.setJson("taaa-store:" + owner, state);
    return count;
  },
};
