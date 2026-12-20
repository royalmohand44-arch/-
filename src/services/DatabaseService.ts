import { get, set } from "idb-keyval";
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { useSyncExternalStore } from "react";

const env = (import.meta as any).env ?? {};

const DEFAULT_SUPABASE_URL = "https://iszalbrvdiykfyyugrgm.supabase.co";
const DEFAULT_SUPABASE_ANON_KEY =
  "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlzemFsYnJ2ZGl5a2Z5eXVncmdtIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY2NTM3NzEsImV4cCI6MjExMjIyOTc3MX0.sN04YltlcoJ5QJUHJNQyOZPp5OZjzGlX95th3QTx3D0";

const supabaseUrl = env.VITE_SUPABASE_URL || DEFAULT_SUPABASE_URL;
const supabaseKey = env.VITE_SUPABASE_ANON_KEY || DEFAULT_SUPABASE_ANON_KEY;

export const supabase: SupabaseClient | null =
  supabaseUrl && supabaseKey
    ? createClient(supabaseUrl, supabaseKey, {
        auth: {
          persistSession: true,
          autoRefreshToken: true,
          detectSessionInUrl: true,
        },
      })
    : null;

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
const listeners = new Set<() => void>();

function notify() {
  listeners.forEach((fn) => fn());
}

export function toast(text: string) {
  window.dispatchEvent(new CustomEvent("notice", { detail: text }));
}

export function useStore() {
  return useSyncExternalStore(
    (fn) => {
      listeners.add(fn);
      return () => {
        listeners.delete(fn);
      };
    },
    () => state,
  );
}

async function safeIdbGet(key: string): Promise<Record<string, any> | null> {
  try {
    return ((await get(key)) as Record<string, any>) || null;
  } catch {
    return null;
  }
}

async function safeIdbSet(key: string, value: Record<string, any>) {
  try {
    await set(key, value);
  } catch {
    toast("تعذر الحفظ الدائم على هذا الجهاز");
  }
}

export const DatabaseService = {
  client: supabase,
  tables: SYNC_TABLES,
  getOwner: () => owner,
  getState: () => state,

  async init() {
    owner =
      (await supabase?.auth.getSession().catch(() => null))?.data.session?.user
        .id || "guest";
    state = (await safeIdbGet(owner)) || {};
    notify();
  },

  async switchOwner(nextOwner: string, seedFromGuest = false) {
    const prevGuest = owner === "guest" ? { ...state } : null;
    owner = nextOwner || "guest";
    const loaded = (await safeIdbGet(owner)) || {};
    if (
      seedFromGuest &&
      prevGuest &&
      Object.keys(prevGuest).length > 0 &&
      Object.keys(loaded).length === 0
    ) {
      state = prevGuest;
      await safeIdbSet(owner, state);
    } else {
      state = loaded;
    }
    notify();
  },

  put(key: string, value: any) {
    state = { ...state, [key]: value };
    notify();
    void safeIdbSet(owner, state);
  },

  merge(partial: Record<string, any>) {
    state = { ...state, ...partial };
    notify();
    void safeIdbSet(owner, state);
  },

  async sync(download: boolean) {
    if (!supabase || owner === "guest") return;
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
      await safeIdbSet(owner, state);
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
      entries.forEach((it) => {
        if (it.note) {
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
    void safeIdbSet(owner, state);
    return count;
  },
};
