import { Audio, Sound } from "expo-av";
import * as FileSystem from "expo-file-system";
import { DatabaseService } from "./DatabaseService";
import { Storage } from "./Storage";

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
const ADHAN_DIR = FileSystem.documentDirectory + "adhan-voices/";

export const ADHAN_VOICES: AdhanVoice[] = [
  { id: "nasser-al-qatami", name: "ناصر القطامي", file: "nasser-al-qatami.mp3", sizeBytes: 1114906, bundled: true },
  { id: "makkah", name: "أذان الحرم المكي", file: "makkah.mp3", sizeBytes: 404928 },
  { id: "mishary-alafasy", name: "مشاري راشد العفاسي", file: "mishary-alafasy.mp3", sizeBytes: 1924493 },
  { id: "abdel-baset", name: "عبد الباسط عبد الصمد", file: "abdel-baset.mp3", sizeBytes: 401544 },
  { id: "al-minshawi", name: "محمد صديق المنشاوي", file: "al-minshawi.mp3", sizeBytes: 503136 },
  { id: "mohammad-rifaat", name: "محمد رفعت", file: "mohammad-rifaat.mp3", sizeBytes: 407304 },
  { id: "ahmad-nuyne", name: "أحمد نعينع", file: "ahmad-nuyne.mp3", sizeBytes: 420120 },
  { id: "ibrahim-al-arkani", name: "إبراهيم الأركاني", file: "ibrahim-al-arkani.mp3", sizeBytes: 1924702 },
  { id: "majed-al-hamathani", name: "ماجد الهمداني", file: "majed-al-hamathani.mp3", sizeBytes: 1808091 },
  { id: "hamad-deghreri", name: "حمد الدغريري", file: "hamad-deghreri.mp3", sizeBytes: 1289195 },
  { id: "mansoor-az-zahrani", name: "منصور الزهراني", file: "mansoor-az-zahrani.mp3", sizeBytes: 1525968 },
  { id: "hamdan-almalki", name: "حمدان المالكي", file: "hamdan-almalki.mp3", sizeBytes: 4267363 },
  { id: "suhaib-khatba", name: "صهيب خطبة", file: "suhaib-khatba.mp3", sizeBytes: 732264 },
  { id: "fajr-malek-chebae", name: "أذان الفجر — مالك شيبة", file: "fajr-malek-chebae.mp3", sizeBytes: 2002442, fajr: true },
];

export function formatBytesMb(bytes: number): string {
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

export function getAdhanVoice(id?: string): AdhanVoice {
  return ADHAN_VOICES.find((v) => v.id === id) || ADHAN_VOICES[0];
}

export function getAdhanFetchUrl(voice: AdhanVoice): string {
  return `${REMOTE_ADHAN_BASE}/${voice.file}`;
}

function localVoiceUri(voice: AdhanVoice): string {
  return ADHAN_DIR + voice.file;
}

export function getSelectedAdhanId(): string {
  try {
    const fromStore = DatabaseService.getState()?.user_preferences?.adhanVoice;
    if (fromStore && ADHAN_VOICES.some((v) => v.id === fromStore)) {
      return fromStore;
    }
  } catch {
    // ignore
  }
  return DEFAULT_ADHAN_ID;
}

export function setSelectedAdhanId(id: string) {
  try {
    const voice = getAdhanVoice(id);
    const cur = DatabaseService.getState()?.user_preferences || {};
    DatabaseService.put("user_preferences", { ...cur, adhanVoice: voice.id });
    void Storage.set(PREF_KEY, voice.id);
  } catch {
    // ignore
  }
}

export async function getDownloadedAdhanIds(): Promise<Set<string>> {
  const out = new Set<string>([DEFAULT_ADHAN_ID]);
  try {
    for (const v of ADHAN_VOICES) {
      if (v.bundled) continue;
      const info = await FileSystem.getInfoAsync(localVoiceUri(v));
      if (info.exists) out.add(v.id);
    }
  } catch {
    // ignore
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
  try {
    await FileSystem.makeDirectoryAsync(ADHAN_DIR, { intermediates: true }).catch(() => {});
    const target = localVoiceUri(voice);
    const res = await FileSystem.downloadAsync(getAdhanFetchUrl(voice), target, undefined, undefined, true);
    onProgress?.(100);
    return !!res?.uri;
  } catch {
    return false;
  }
}

export async function deleteAdhanVoice(id: string): Promise<void> {
  const voice = getAdhanVoice(id);
  if (voice.bundled) return;
  try {
    await FileSystem.deleteAsync(localVoiceUri(voice), { idempotent: true });
    if (getSelectedAdhanId() === id) {
      setSelectedAdhanId(DEFAULT_ADHAN_ID);
    }
    if (playingId === id) stopAdhanVoice();
  } catch {
    // ignore
  }
}

let activeSound: Sound | null = null;
let playingId: string | null = null;

const audioStateListeners = new Set<(playingId: string | null) => void>();
export function onAdhanAudioState(fn: (playingId: string | null) => void) {
  audioStateListeners.add(fn);
  return () => audioStateListeners.delete(fn);
}
function emitAudioState() {
  audioStateListeners.forEach((fn) => fn(playingId));
}

export function getPlayingAdhanId() {
  return playingId;
}

export function stopAdhanVoice() {
  try {
    activeSound?.stopAsync().catch(() => {});
    activeSound?.unloadAsync().catch(() => {});
  } catch {
    // ignore
  }
  activeSound = null;
  playingId = null;
  emitAudioState();
}

export async function playAdhanVoice(requestedId?: string): Promise<boolean> {
  const voice = getAdhanVoice(requestedId || getSelectedAdhanId());
  stopAdhanVoice();

  let uri: string;
  if (voice.bundled) {
    // Bundled in the app package under assets/adxan
    uri = require(`../../assets/adhan/${voice.file}`);
  } else {
    const info = await FileSystem.getInfoAsync(localVoiceUri(voice));
    if (!info.exists) return false;
    uri = localVoiceUri(voice);
  }

  try {
    await Audio.setAudioModeAsync({ playsInSilentMode: true, staysActiveInBackground: true });
    const { sound } = await Audio.Sound.createAsync(
      { uri },
      { shouldPlay: true },
      (status) => {
        if (status.isLoaded && status.didJustFinish) {
          stopAdhanVoice();
        }
      },
    );
    activeSound = sound;
    playingId = voice.id;
    emitAudioState();
    return true;
  } catch {
    playingId = null;
    emitAudioState();
    return false;
  }
}

export async function playCurrentAdhan(): Promise<boolean> {
  return playAdhanVoice(getSelectedAdhanId());
}
