import { useSyncExternalStore } from "react";
import { Audio, Sound, setAudioModeAsync } from "expo-av";
import { DatabaseService } from "./DatabaseService";
import { CacheService } from "./CacheService";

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

export const OFFLINE_AUDIO_DIR = "taaa-audio-offline";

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

let sound: Sound | null = null;
let sleepTimeoutId: ReturnType<typeof setTimeout> | null = null;

const listeners = new Set<() => void>();
function emit() {
  listeners.forEach((fn) => fn());
}

function patch(next: Partial<AudioSnapshot>) {
  snap = { ...snap, ...next };
  emit();
}

function clearSleepTimer() {
  if (sleepTimeoutId !== null) {
    clearTimeout(sleepTimeoutId);
    sleepTimeoutId = null;
  }
}

export async function ensureAudioMode() {
  try {
    await setAudioModeAsync({
      playsInSilentMode: true,
      staysActiveInBackground: true,
      shouldPlayInSilentMode: true,
      interruptionMode: "doNotMix",
    });
  } catch {
    // ignore
  }
}

function unloadCurrent() {
  if (sound) {
    sound.unloadAsync().catch(() => {});
    sound = null;
  }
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

async function startPlayback(uri: string, rate: number, volume: number) {
  await unloadCurrent();
  const { sound: snd } = await Audio.Sound.createAsync(
    { uri },
    { shouldPlay: true, rate, volume, progressUpdateIntervalMillis: 500 },
    (status) => {
      if (!status.isLoaded) {
        if ("error" in status && status.error) {
          patch({
            loading: false,
            playing: false,
            error: "تعذر تشغيل التلاوة. تحقق من الاتصال أو جرّب قارئاً آخر.",
          });
        }
        return;
      }
      patch({
        currentTime: (status.positionMillis || 0) / 1000,
        duration: (status.durationMillis || 0) / 1000,
        playing: !!status.isPlaying,
        loading: false,
      });
      if (status.didJustFinish) {
        handleEnded();
      }
    },
  );
  sound = snd;
}

function handleEnded() {
  if (snap.sleepMode === "track") {
    clearSleepTimer();
    patch({ playing: false, sleepMode: "off", sleepEndsAt: null });
    return;
  }
  if (snap.repeat === "one") {
    AudioService.seek(0);
    AudioService.togglePlay();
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

  async playTrack(
    track: AudioTrack,
    queue?: AudioTrack[],
    index = 0,
    opts?: { repeat?: RepeatMode; loopLimit?: number; resetLoops?: boolean },
  ) {
    await ensureAudioMode();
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

    const savedRate = Number(
      DatabaseService.getState().user_preferences?.audioRate || snap.rate || 1,
    );
    if (savedRate !== snap.rate) patch({ rate: savedRate });
    const volume = snap.muted ? 0 : snap.volume;

    try {
      // Offline copy if previously downloaded
      const local = await AudioService.localUriFor(track.url);
      await startPlayback(local || track.url, savedRate, volume);
      saveLastListening(track);
    } catch {
      patch({
        loading: false,
        playing: false,
        error: "تعذر بدء التشغيل. اضغط تشغيل للمحاولة أو تحقق من الاتصال.",
      });
    }
  },

  playAt(index: number) {
    const target = snap.queue[index];
    if (!target) return;
    AudioService.playTrack(target, snap.queue, index);
  },

  togglePlay() {
    if (!sound || !snap.track) return;
    if (snap.playing) {
      sound.pauseAsync().catch(() => {});
    } else {
      sound.playAsync().catch(() =>
        patch({ error: "تعذر استكمال التشغيل. تحقق من الاتصال." }),
      );
    }
  },

  pause() {
    sound?.pauseAsync().catch(() => {});
  },

  async stopAndClose() {
    clearSleepTimer();
    await unloadCurrent();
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
    if (snap.currentTime > 4) {
      AudioService.seek(0);
      return;
    }
    if (snap.queueIndex > 0) {
      AudioService.playAt(snap.queueIndex - 1);
    }
  },

  async seek(time: number) {
    if (!sound || !isFinite(time)) return;
    const millis = Math.max(0, time * 1000);
    await sound.setPositionAsync(millis).catch(() => {});
    patch({ currentTime: time });
  },

  setVolume(vol: number) {
    const v = Math.max(0, Math.min(1, vol));
    sound?.setVolumeAsync(v).catch(() => {});
    patch({ volume: v, muted: v === 0 });
  },

  toggleMute() {
    const muted = !snap.muted;
    const v = muted ? 0 : snap.volume || 1;
    sound?.setVolumeAsync(v).catch(() => {});
    patch({ muted });
  },

  async setRate(rate: number) {
    sound?.setRateAsync(rate, true).catch(() => {});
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
    sleepTimeoutId = setTimeout(() => {
      sound?.pauseAsync().catch(() => {});
      sleepTimeoutId = null;
      patch({ playing: false, sleepMode: "off", sleepEndsAt: null });
    }, ms);
    patch({ sleepMode: mode, sleepEndsAt: endsAt });
  },

  async localUriFor(url: string): Promise<string | null> {
    try {
      const { Storage } = await import("./Storage");
      const paths = (await Storage.getJson<string[]>("taaa-audio-offline")) || [];
      if (!paths.includes(url)) return null;
      const { FileSystem } = await import("expo-file-system");
      const filename = url.split("/").pop() || "audio.mp3";
      const target = (FileSystem as any).documentDirectory + "taaa-audio/" + filename;
      const info = await (FileSystem as any).getInfoAsync(target);
      return info.exists ? (FileSystem as any).uri + "" : null;
    } catch {
      return null;
    }
  },

  async listCachedUrls(): Promise<Set<string>> {
    try {
      const { Storage } = await import("./Storage");
      const paths = (await Storage.getJson<string[]>("taaa-audio-offline")) || [];
      return new Set(paths);
    } catch {
      return new Set();
    }
  },

  async downloadTrack(url: string): Promise<void> {
    const { FileSystem } = await import("expo-file-system");
    const filename = url.split("/").pop() || `track-${Date.now()}.mp3`;
    const dir = (FileSystem as any).documentDirectory + "taaa-audio/";
    try {
      await (FileSystem as any).makeDirectoryAsync(dir, { intermediates: true });
    } catch {
      // exists
    }
    const target = dir + filename;
    const { uri } = await (FileSystem as any).downloadAsync(url, target);
    if (!uri) throw new Error("تعذر تنزيل التلاوة");
    const { Storage } = await import("./Storage");
    const paths = (await Storage.getJson<string[]>("taaa-audio-offline")) || [];
    if (!paths.includes(url)) {
      paths.push(url);
      await Storage.setJson("taaa-audio-offline", paths);
    }
  },

  async removeCachedTrack(url: string): Promise<void> {
    const { FileSystem } = await import("expo-file-system");
    const { Storage } = await import("./Storage");
    const filename = url.split("/").pop() || "";
    const target = (FileSystem as any).documentDirectory + "taaa-audio/" + filename;
    await (FileSystem as any).deleteAsync(target, { idempotent: true }).catch(() => {});
    const paths = (await Storage.getJson<string[]>("taaa-audio-offline")) || [];
    await Storage.setJson(
      "taaa-audio-offline",
      paths.filter((p) => p !== url),
    );
  },
};
