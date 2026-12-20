import { DatabaseService } from "./DatabaseService";

export interface AdhanVoice {
  id: string;
  name: string;
  file: string;
  sizeBytes: number;
  bundled?: boolean;
  fajr?: boolean;
}

export const ADHAN_CACHE_NAME = "taaa-adhan-voices-1";
export const DEFAULT_ADHAN_ID = "nasser-al-qatami";
const PREF_KEY = "taaa_selected_adhan";
const REMOTE_ADHAN_BASE = "https://mr1-taaa.vercel.app/adhan";

export const ADHAN_VOICES: AdhanVoice[] = [
  {
    id: "nasser-al-qatami",
    name: "ناصر القطامي",
    file: "nasser-al-qatami.mp3",
    sizeBytes: 1114906,
    bundled: true,
  },
  {
    id: "makkah",
    name: "أذان الحرم المكي",
    file: "makkah.mp3",
    sizeBytes: 404928,
  },
  {
    id: "mishary-alafasy",
    name: "مشاري راشد العفاسي",
    file: "mishary-alafasy.mp3",
    sizeBytes: 1924493,
  },
  {
    id: "abdel-baset",
    name: "عبد الباسط عبد الصمد",
    file: "abdel-baset.mp3",
    sizeBytes: 401544,
  },
  {
    id: "al-minshawi",
    name: "محمد صديق المنشاوي",
    file: "al-minshawi.mp3",
    sizeBytes: 503136,
  },
  {
    id: "mohammad-rifaat",
    name: "محمد رفعت",
    file: "mohammad-rifaat.mp3",
    sizeBytes: 407304,
  },
  {
    id: "ahmad-nuyne",
    name: "أحمد نعينع",
    file: "ahmad-nuyne.mp3",
    sizeBytes: 420120,
  },
  {
    id: "ibrahim-al-arkani",
    name: "إبراهيم الأركاني",
    file: "ibrahim-al-arkani.mp3",
    sizeBytes: 1924702,
  },
  {
    id: "majed-al-hamathani",
    name: "ماجد الهمداني",
    file: "majed-al-hamathani.mp3",
    sizeBytes: 1808091,
  },
  {
    id: "hamad-deghreri",
    name: "حمد الدغريري",
    file: "hamad-deghreri.mp3",
    sizeBytes: 1289195,
  },
  {
    id: "mansoor-az-zahrani",
    name: "منصور الزهراني",
    file: "mansoor-az-zahrani.mp3",
    sizeBytes: 1525968,
  },
  {
    id: "hamdan-almalki",
    name: "حمدان المالكي",
    file: "hamdan-almalki.mp3",
    sizeBytes: 4267363,
  },
  {
    id: "suhaib-khatba",
    name: "صهيب خطبة",
    file: "suhaib-khatba.mp3",
    sizeBytes: 732264,
  },
  {
    id: "fajr-malek-chebae",
    name: "أذان الفجر — مالك شيبة",
    file: "fajr-malek-chebae.mp3",
    sizeBytes: 2002442,
    fajr: true,
  },
];

export function formatBytesMb(bytes: number): string {
  const mb = bytes / (1024 * 1024);
  if (mb < 1) return `${mb.toFixed(1)} MB`;
  return `${mb.toFixed(1)} MB`;
}

export function getAdhanVoice(id?: string): AdhanVoice {
  return (
    ADHAN_VOICES.find((v) => v.id === id) ||
    ADHAN_VOICES.find((v) => v.id === DEFAULT_ADHAN_ID)!
  );
}

export function getAdhanCacheKey(voice: AdhanVoice): string {
  return `/adhan/${voice.file}`;
}

export function getAdhanFetchUrl(voice: AdhanVoice): string {
  if (voice.bundled) return `/adhan/${voice.file}`;
  const isCapacitorLocal =
    typeof location !== "undefined" &&
    (location.hostname === "localhost" ||
      location.protocol === "capacitor:" ||
      location.protocol === "ionic:");
  return isCapacitorLocal
    ? `${REMOTE_ADHAN_BASE}/${voice.file}`
    : `/adhan/${voice.file}`;
}

export function getSelectedAdhanId(): string {
  try {
    const fromStore = DatabaseService.getState()?.user_preferences?.adhanVoice;
    if (fromStore && ADHAN_VOICES.some((v) => v.id === fromStore)) {
      return fromStore;
    }
    const saved = localStorage.getItem(PREF_KEY);
    if (saved && ADHAN_VOICES.some((v) => v.id === saved)) return saved;
  } catch {
    // ignore storage errors
  }
  return DEFAULT_ADHAN_ID;
}

export function setSelectedAdhanId(id: string) {
  const voice = getAdhanVoice(id);
  try {
    localStorage.setItem(PREF_KEY, voice.id);
    const cur = DatabaseService.getState()?.user_preferences || {};
    DatabaseService.put("user_preferences", { ...cur, adhanVoice: voice.id });
  } catch {
    // ignore storage errors
  }
}

export async function getDownloadedAdhanIds(): Promise<Set<string>> {
  const out = new Set<string>([DEFAULT_ADHAN_ID]);
  if (typeof caches === "undefined") return out;
  try {
    const cache = await caches.open(ADHAN_CACHE_NAME);
    const keys = await cache.keys();
    for (const v of ADHAN_VOICES) {
      if (v.bundled) continue;
      const target = getAdhanCacheKey(v);
      if (keys.some((req) => new URL(req.url).pathname === target)) {
        out.add(v.id);
      }
    }
  } catch {
    // ignore cache errors
  }
  return out;
}

export async function downloadAdhanVoice(
  voice: AdhanVoice,
  onProgress?: (pct: number) => void,
): Promise<boolean> {
  if (voice.bundled) {
    onProgress?.(100);
    return true;
  }
  if (typeof caches === "undefined") return false;
  try {
    const res = await fetch(getAdhanFetchUrl(voice), { cache: "no-store" });
    if (!res.ok) return false;
    const total =
      Number(res.headers.get("content-length") || 0) || voice.sizeBytes;
    const reader = res.body?.getReader();
    let blob: Blob;
    if (reader) {
      const chunks: Uint8Array[] = [];
      let received = 0;
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        if (value) {
          chunks.push(value);
          received += value.byteLength;
          if (total > 0) {
            onProgress?.(Math.min(99, Math.round((received / total) * 100)));
          }
        }
      }
      blob = new Blob(chunks as BlobPart[], { type: "audio/mpeg" });
    } else {
      blob = await res.blob();
    }
    const cache = await caches.open(ADHAN_CACHE_NAME);
    const cacheReq = new Request(
      new URL(getAdhanCacheKey(voice), location.origin).href,
    );
    await cache.put(
      cacheReq,
      new Response(blob, {
        headers: {
          "Content-Type": "audio/mpeg",
          "Content-Length": String(blob.size),
        },
      }),
    );
    onProgress?.(100);
    return true;
  } catch {
    return false;
  }
}

export async function deleteAdhanVoice(id: string): Promise<void> {
  const voice = getAdhanVoice(id);
  if (voice.bundled || typeof caches === "undefined") return;
  try {
    const cache = await caches.open(ADHAN_CACHE_NAME);
    const cacheReq = new Request(
      new URL(getAdhanCacheKey(voice), location.origin).href,
    );
    await cache.delete(cacheReq);
    if (getSelectedAdhanId() === id) {
      setSelectedAdhanId(DEFAULT_ADHAN_ID);
    }
    if (playingId === id) stopAdhanVoice();
  } catch {
    // ignore errors
  }
}

let activeAudio: HTMLAudioElement | null = null;
let activeBlobUrl: string | null = null;
let playingId: string | null = null;

function emitAudioState() {
  window.dispatchEvent(
    new CustomEvent("adhan-audio-state", { detail: { playingId } }),
  );
}

export function getPlayingAdhanId() {
  return playingId;
}

export function stopAdhanVoice() {
  try {
    if (activeAudio) {
      activeAudio.pause();
      activeAudio.src = "";
      activeAudio = null;
    }
    if (activeBlobUrl) {
      URL.revokeObjectURL(activeBlobUrl);
      activeBlobUrl = null;
    }
  } catch {
    // ignore
  }
  playingId = null;
  emitAudioState();
}

export async function playAdhanVoice(requestedId?: string): Promise<boolean> {
  const voice = getAdhanVoice(requestedId || getSelectedAdhanId());
  stopAdhanVoice();

  let src = `/adhan/${voice.file}`;
  let blobUrl: string | null = null;

  if (!voice.bundled) {
    let found = false;
    if (typeof caches !== "undefined") {
      try {
        const cache = await caches.open(ADHAN_CACHE_NAME);
        const cacheReq = new Request(
          new URL(getAdhanCacheKey(voice), location.origin).href,
        );
        const hit = await cache.match(cacheReq);
        if (hit) {
          const blob = await hit.blob();
          blobUrl = URL.createObjectURL(blob);
          src = blobUrl;
          found = true;
        }
      } catch {
        // ignore cache errors
      }
    }
    // Fallback to bundled offline Nasser Al-Qatami if selected voice isn't downloaded
    if (!found) {
      src = `/adhan/${getAdhanVoice(DEFAULT_ADHAN_ID).file}`;
    }
  }

  try {
    const audio = new Audio(src);
    audio.preload = "auto";
    activeAudio = audio;
    activeBlobUrl = blobUrl;
    playingId = voice.id;
    emitAudioState();
    audio.onended = () => {
      if (activeAudio === audio) stopAdhanVoice();
    };
    audio.onerror = () => {
      if (activeAudio === audio) stopAdhanVoice();
    };
    await audio.play();
    return true;
  } catch {
    if (blobUrl) URL.revokeObjectURL(blobUrl);
    activeAudio = null;
    activeBlobUrl = null;
    playingId = null;
    emitAudioState();
    return false;
  }
}
