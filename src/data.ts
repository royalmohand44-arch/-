import { useEffect, useState } from "react";
import {
  CacheService,
  DatabaseService,
  normalizeArabic,
  toast,
  useStore,
  ADHKAR_GROUPS,
  EXTRA_ADHKAR,
  HADITH_TOPICS,
  type HadithTuple,
  type Surah,
  type Verse,
  type ZikrItem,
} from "./services";

export const db = DatabaseService.client;
export const tables = [...DatabaseService.tables];
export { useStore, toast };
export const init = () => DatabaseService.init();
export const put = (key: string, value: any) => DatabaseService.put(key, value);
export const sync = (download: boolean) => DatabaseService.sync(download);

export const go = (path: string) => {
  if (location.hash !== "#" + path) {
    history.pushState({ inside: true }, "", "#" + path);
    window.dispatchEvent(new Event("hashchange"));
  }
};

export const norm = normalizeArabic;

export type { Verse, Surah };
export type Hadith = HadithTuple;
export type Zikr = ZikrItem;

export async function load(path: string) {
  return CacheService.fetchJson<any>(path, {
    validate: (x) =>
      path.includes("alquran.cloud") ? x?.code === 200 && !!x?.data : true,
  }).then((x) => {
    if (path === "/quran.json") {
      x.forEach((s: Surah) =>
        s.verses.forEach((v) => Object.assign(v, { name: s.name, surah: s.id })),
      );
    }
    return x;
  });
}

export function useFile<T>(path: string) {
  const [res, change] = useState<{ path: string; data?: T; error?: boolean }>({
    path: "",
  });
  useEffect(() => {
    let live = true;
    if (path) {
      load(path).then(
        (data) => live && change({ path, data }),
        () => live && change({ path, error: true }),
      );
    }
    return () => {
      live = false;
    };
  }, [path]);
  return res.path === path ? res : { path };
}

export const editions = {
  "ar.muyassar": "التفسير الميسر • نخبة من علماء التفسير",
  "ar.jalalayn": "الجلالين • المحلي والسيوطي",
  arabic_mokhtasar: "المختصر في التفسير • QuranEnc",
  english_saheeh: "English • Saheeh International (QuranEnc)",
  "en.sahih": "English • Saheeh International",
  "en.asad": "English • Muhammad Asad",
};

export const api = "https://api.alquran.cloud/v1/";

// Keep indices 0..8 matching public/0.webp..8.webp
export const descriptions = [
  "القرآن الكريم",
  "الحديث الشريف",
  "الأذكار والأدعية",
  "اتجاه القبلة",
  "مواقيت الصلاة",
  "المكتبة الإسلامية",
  "أسماء الله الحسنى",
  "التسبيح",
  "التفسير",
  "التلاوات الصوتية",
  "متابعة الختمة",
  "متابعة الحفظ والمراجعة",
  "أكاديمية التجويد",
  "التقويم الهجري",
  "حاسبة الزكاة",
  "دليل الحج والعمرة",
  "المساعد الإسلامي",
];

export const paths = [
  "quran",
  "hadith",
  "adhkar",
  "qibla",
  "prayer",
  "library",
  "names",
  "tasbih",
  "tafsir",
  "audio",
  "khatma",
  "hifz",
  "tajweed",
  "calendar",
  "zakat",
  "hajj",
  "assistant",
];

export const books = ["صحيح البخاري", "صحيح مسلم"];
export const topics = HADITH_TOPICS;

export const beads = [
  "سبحان الله وبحمده",
  "سبحان الله العظيم",
  "لا حول ولا قوة إلا بالله",
  "سبحان الله",
  "الحمد لله",
  "الله أكبر",
  "أستغفر الله",
  "لا إله إلا الله",
];

export const groups = [...ADHKAR_GROUPS];
export const extra = EXTRA_ADHKAR;

export const library = [
  ["العقيدة", "التوحيد", "البخاري", 97],
  ["الفقه", "الطهارة", "مسلم", 2],
  ["السيرة النبوية", "المغازي", "البخاري", 64],
  ["قصص الأنبياء", "أحاديث الأنبياء", "البخاري", 60],
  ["علوم القرآن", "فضائل القرآن", "البخاري", 66],
  ["علوم الحديث", "مقدمة صحيح مسلم", "مسلم", 0],
  ["الأخلاق والآداب", "الأدب", "البخاري", 78],
  ["الدعوات والرقائق", "الدعوات", "البخاري", 80],
  ["المعاملات والبيوع", "البيوع", "البخاري", 34],
] as const;
