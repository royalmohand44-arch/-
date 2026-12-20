import { useSyncExternalStore } from "react";
import { CacheService } from "./CacheService";
import { DatabaseService } from "./DatabaseService";

export interface ReciterMoshaf {
  id: number;
  name: string;
  server: string;
  surah_total: number;
  surah_list: string;
}

export interface MP3Reciter {
  id: number;
  name: string;
  letter: string;
  moshaf: ReciterMoshaf[];
}

export interface AyahReciter {
  id: string;
  name: string;
  riwayah: string;
}

export const AYAH_RECITERS: AyahReciter[] = [
  { id: "ar.alafasy", name: "مشاري راشد العفاسي", riwayah: "حفص عن عاصم" },
  { id: "ar.husary", name: "محمود خليل الحصري", riwayah: "حفص عن عاصم" },
  { id: "ar.abdulbasitmurattal", name: "عبد الباسط عبد الصمد (مرتل)", riwayah: "حفص عن عاصم" },
  { id: "ar.minshawi", name: "محمد صديق المنشاوي", riwayah: "حفص عن عاصم" },
  { id: "ar.mahermuaiqly", name: "ماهر المعيقلي", riwayah: "حفص عن عاصم" },
  { id: "ar.shaatree", name: "أبو بكر الشاطري", riwayah: "حفص عن عاصم" },
  { id: "ar.saoodshuraym", name: "سعود الشريم", riwayah: "حفص عن عاصم" },
];

export type RepeatMode = "off" | "one" | "all";
export type SleepTimerMode = "off" | "track" | 15 | 30 | 60;

export const OFFLINE_AUDIO_CACHE = "taaa-audio-offline-1";

export interface AudioTrack {
  url: string;
  title: string;
  subtitle: string;
  mode: "surah" | "ayah";
  surahId: number;
  ayahNum?: number;
  reciterId: string;
}

export interface AudioSnapshot {
  track: AudioTrack | null;
  queue: AudioTrack[];
  queueIndex: number;
  playing: boolean;
  loading: boolean;
  error: string | null;
  currentTime: number;
  duration: number;
  volume: number;
  muted: boolean;
  rate: number;
  repeat: RepeatMode;
  sleepMode: SleepTimerMode;
  sleepEndsAt: number | null;
  loopLimit: number;
  loopsCompleted: number;
}

let audioEl: HTMLAudioElement | null = null;
try {
  audioEl = typeof Audio !== "undefined" ? new Audio() : null;
  if (audioEl) {
    audioEl.preload = "metadata";
  }
} catch {
  audioEl = null;
}

let snap: AudioSnapshot = {
  track: null,
  queue: [],
  queueIndex: -1,
  playing: false,
  loading: false,
  error: null,
  currentTime: 0,
  duration: 0,
  volume: 1,
  muted: false,
  rate: 1,
  repeat: "off",
  sleepMode: "off",
  sleepEndsAt: null,
  loopLimit: 0,
  loopsCompleted: 0,
};

let sleepTimeoutId: number | null = null;
let currentBlobUrl: string | null = null;

function revokeBlobUrl() {
  if (currentBlobUrl) {
    try {
      URL.revokeObjectURL(currentBlobUrl);
    } catch {
      // ignore
    }
    currentBlobUrl = null;
  }
}

function clearSleepTimer() {
  if (sleepTimeoutId !== null) {
    window.clearTimeout(sleepTimeoutId);
    sleepTimeoutId = null;
  }
}

function updateMediaSession(track: AudioTrack | null) {
  try {
    if (typeof navigator === "undefined" || !("mediaSession" in navigator)) return;
    const ms = navigator.mediaSession;
    if (!track) {
      ms.metadata = null;
      return;
    }
    if (typeof MediaMetadata !== "undefined") {
      ms.metadata = new MediaMetadata({
        title: track.title,
        artist: track.subtitle,
        album: "MR1 طاعة | TAA'A",
        artwork: [
          { src: "/app192.png", sizes: "192x192", type: "image/png" },
          { src: "/app512.png", sizes: "512x512", type: "image/png" },
        ],
      });
    }
    ms.setActionHandler("play", () => AudioService.togglePlay());
    ms.setActionHandler("pause", () => AudioService.pause());
    ms.setActionHandler("previoustrack", () => AudioService.prev());
    ms.setActionHandler("nexttrack", () => AudioService.next());
    ms.setActionHandler("seekto", (d) => {
      if (typeof d.seekTime === "number") AudioService.seek(d.seekTime);
    });
  } catch {
    // ignore unsupported browsers
  }
}

const listeners = new Set<() => void>();
function emit() {
  listeners.forEach((fn) => fn());
}

function patch(next: Partial<AudioSnapshot>) {
  snap = { ...snap, ...next };
  emit();
}

function saveLastListening(track: AudioTrack) {
  const prefs = DatabaseService.getState().user_preferences || {};
  DatabaseService.put("user_preferences", {
    ...prefs,
    lastAudio: {
      url: track.url,
      title: track.title,
      subtitle: track.subtitle,
      surahId: track.surahId,
      reciterId: track.reciterId,
      mode: track.mode,
    },
  });
}

if (audioEl) {
  audioEl.addEventListener("loadstart", () => patch({ loading: true, error: null }));
  audioEl.addEventListener("canplay", () => patch({ loading: false }));
  audioEl.addEventListener("play", () => patch({ playing: true, error: null }));
  audioEl.addEventListener("pause", () => patch({ playing: false }));
  audioEl.addEventListener("timeupdate", () =>
    patch({ currentTime: audioEl.currentTime, duration: audioEl.duration || 0 }),
  );
  audioEl.addEventListener("loadedmetadata", () =>
    patch({ duration: audioEl.duration || 0 }),
  );
  audioEl.addEventListener("error", () => {
    patch({
      loading: false,
      playing: false,
      error: "تعذر تشغيل التلاوة. تحقق من الاتصال أو جرّب قارئاً آخر.",
    });
  });
  audioEl.addEventListener("ended", () => {
    if (snap.sleepMode === "track") {
      clearSleepTimer();
      patch({ playing: false, sleepMode: "off", sleepEndsAt: null });
      return;
    }
    if (snap.repeat === "one") {
      audioEl!.currentTime = 0;
      audioEl!.play().catch(() => {});
      return;
    }
    if (snap.queueIndex >= 0 && snap.queueIndex + 1 < snap.queue.length) {
      AudioService.playAt(snap.queueIndex + 1);
    } else if (snap.repeat === "all" && snap.queue.length > 0) {
      const done = snap.loopsCompleted + 1;
      if (snap.loopLimit > 0 && done >= snap.loopLimit) {
        patch({ playing: false, loopsCompleted: done, repeat: "off", loopLimit: 0 });
      } else {
        patch({ loopsCompleted: done });
        AudioService.playAt(0);
      }
    } else {
      patch({ playing: false });
    }
  });
}

export function useAudioState(): AudioSnapshot {
  return useSyncExternalStore(
    (fn) => {
      listeners.add(fn);
      return () => {
        listeners.delete(fn);
      };
    },
    () => snap,
  );
}

export const MP3QURAN_API = "https://mp3quran.net/api/v3/reciters?language=ar";

export const AudioService = {
  ayahReciters: AYAH_RECITERS,

  buildAyahUrl(reciterId: string, globalAyahNum: number): string {
    return `https://cdn.islamic.network/quran/audio/128/${reciterId}/${globalAyahNum}.mp3`;
  },

  buildSurahUrl(server: string, surahId: number): string {
    const clean = server.endsWith("/") ? server : server + "/";
    return `${clean}${String(surahId).padStart(3, "0")}.mp3`;
  },

  async fetchMP3Reciters(): Promise<MP3Reciter[]> {
    const json = await CacheService.fetchJson<{ reciters: MP3Reciter[] }>(
      MP3QURAN_API,
      {
        persistKey: "mp3quran-reciters-ar",
        timeoutMs: 14000,
        validate: (x) => Array.isArray(x?.reciters) && x.reciters.length > 0,
      },
    );
    return json.reciters;
  },

  playTrack(
    track: AudioTrack,
    queue?: AudioTrack[],
    index = 0,
    opts?: { repeat?: RepeatMode; loopLimit?: number; resetLoops?: boolean },
  ) {
    if (!audioEl) return;
    revokeBlobUrl();
    const nextQueue = queue && queue.length ? queue : [track];
    const nextIdx = queue ? Math.max(0, Math.min(index, queue.length - 1)) : 0;
    patch({
      track,
      queue: nextQueue,
      queueIndex: nextIdx,
      currentTime: 0,
      duration: 0,
      error: null,
      loading: true,
      ...(opts?.repeat !== undefined ? { repeat: opts.repeat } : {}),
      ...(opts?.loopLimit !== undefined ? { loopLimit: opts.loopLimit } : {}),
      ...(opts?.resetLoops ? { loopsCompleted: 0 } : {}),
    });
    updateMediaSession(track);

    const startPlayback = (src: string) => {
      if (!audioEl || snap.track?.url !== track.url) return;
      const savedRate = Number(
        DatabaseService.getState().user_preferences?.audioRate || snap.rate || 1,
      );
      audioEl.src = src;
      audioEl.volume = snap.muted ? 0 : snap.volume;
      audioEl.playbackRate = savedRate;
      if (savedRate !== snap.rate) patch({ rate: savedRate });
      audioEl.play().catch(() => {
        patch({
          loading: false,
          playing: false,
          error: "تعذر بدء التشغيل. اضغط تشغيل للمحاولة أو تحقق من الاتصال.",
        });
      });
    };

    if (typeof caches !== "undefined") {
      caches
        .open(OFFLINE_AUDIO_CACHE)
        .then((c) => c.match(track.url))
        .then((hit) => (hit ? hit.blob() : null))
        .then((blob) => {
          if (blob) {
            currentBlobUrl = URL.createObjectURL(blob);
            startPlayback(currentBlobUrl);
          } else {
            startPlayback(track.url);
          }
        })
        .catch(() => startPlayback(track.url));
    } else {
      startPlayback(track.url);
    }

    saveLastListening(track);
  },

  playAt(index: number) {
    const target = snap.queue[index];
    if (!target) return;
    AudioService.playTrack(target, snap.queue, index);
  },

  togglePlay() {
    if (!audioEl || !snap.track) return;
    if (audioEl.paused) {
      audioEl.play().catch(() =>
        patch({ error: "تعذر استكمال التشغيل. تحقق من الاتصال." }),
      );
    } else {
      audioEl.pause();
    }
  },

  pause() {
    audioEl?.pause();
  },

  stopAndClose() {
    clearSleepTimer();
    revokeBlobUrl();
    if (audioEl) {
      audioEl.pause();
      audioEl.removeAttribute("src");
      audioEl.load();
    }
    updateMediaSession(null);
    patch({
      track: null,
      queue: [],
      queueIndex: -1,
      playing: false,
      loading: false,
      currentTime: 0,
      duration: 0,
      error: null,
      sleepMode: "off",
      sleepEndsAt: null,
      loopLimit: 0,
      loopsCompleted: 0,
    });
  },

  next() {
    if (snap.queueIndex + 1 < snap.queue.length) {
      AudioService.playAt(snap.queueIndex + 1);
    } else if (snap.repeat === "all" && snap.queue.length > 0) {
      AudioService.playAt(0);
    }
  },

  prev() {
    if (audioEl && audioEl.currentTime > 4) {
      audioEl.currentTime = 0;
      return;
    }
    if (snap.queueIndex > 0) {
      AudioService.playAt(snap.queueIndex - 1);
    }
  },

  seek(time: number) {
    if (!audioEl || !isFinite(time)) return;
    audioEl.currentTime = Math.max(0, Math.min(time, audioEl.duration || time));
  },

  setVolume(vol: number) {
    const v = Math.max(0, Math.min(1, vol));
    if (audioEl) audioEl.volume = v;
    patch({ volume: v, muted: v === 0 });
  },

  toggleMute() {
    const muted = !snap.muted;
    if (audioEl) audioEl.volume = muted ? 0 : snap.volume || 1;
    patch({ muted });
  },

  setRate(rate: number) {
    if (audioEl) audioEl.playbackRate = rate;
    patch({ rate });
  },

  cycleRepeat() {
    const order: RepeatMode[] = ["off", "one", "all"];
    const next = order[(order.indexOf(snap.repeat) + 1) % order.length];
    patch({ repeat: next, loopLimit: 0, loopsCompleted: 0 });
  },

  setSleepTimer(mode: SleepTimerMode) {
    clearSleepTimer();
    if (mode === "off") {
      patch({ sleepMode: "off", sleepEndsAt: null });
      return;
    }
    if (mode === "track") {
      patch({ sleepMode: "track", sleepEndsAt: null });
      return;
    }
    const ms = mode * 60_000;
    const endsAt = Date.now() + ms;
    sleepTimeoutId = window.setTimeout(() => {
      audioEl?.pause();
      sleepTimeoutId = null;
      patch({ playing: false, sleepMode: "off", sleepEndsAt: null });
    }, ms);
    patch({ sleepMode: mode, sleepEndsAt: endsAt });
  },

  async listCachedUrls(): Promise<Set<string>> {
    try {
      if (typeof caches === "undefined") return new Set();
      const cache = await caches.open(OFFLINE_AUDIO_CACHE);
      const reqs = await cache.keys();
      return new Set(reqs.map((r) => r.url));
    } catch {
      return new Set();
    }
  },

  async downloadTrack(url: string): Promise<void> {
    if (typeof caches === "undefined") {
      throw new Error("المتصفح لا يدعم حفظ الصوت دون إنترنت");
    }
    const res = await fetch(url);
    if (!res.ok) throw new Error("تعذر تنزيل التلاوة");
    const cache = await caches.open(OFFLINE_AUDIO_CACHE);
    await cache.put(url, res);
  },

  async removeCachedTrack(url: string): Promise<void> {
    if (typeof caches === "undefined") return;
    const cache = await caches.open(OFFLINE_AUDIO_CACHE);
    await cache.delete(url);
  },
};
