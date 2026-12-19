import { CacheService } from "./CacheService";

export type Verse = {
  id: number;
  text: string;
  page: number;
  juz: number;
  num: number;
  name: string;
  surah: number;
};

export type Surah = {
  id: number;
  name: string;
  verses: Verse[];
  type: string;
};

export interface AyahEnrichment {
  hizbQuarter?: number;
  manzil?: number;
  ruku?: number;
  sajda?: boolean;
}

export interface WordMeaning {
  id: number;
  position: number;
  text_uthmani: string;
  transliteration?: string;
  translation?: string;
}

export interface QuranTopic {
  id: string;
  title: string;
  description: string;
  refs: [number, number][]; // [surahId, ayahId]
}

// Verified Quranic thematic index mapped directly to local surah:ayah pairs
export const QURAN_TOPICS: QuranTopic[] = [
  {
    id: "tawhid",
    title: "التوحيد وعظمة الله",
    description: "آيات في وحدانية الله وأسمائه وصفاته",
    refs: [
      [112, 1],
      [2, 255],
      [59, 22],
      [59, 23],
      [59, 24],
      [3, 18],
    ],
  },
  {
    id: "patience",
    title: "الصبر والثبات",
    description: "آيات تعين على الصبر والرضا عند الشدائد",
    refs: [
      [2, 153],
      [2, 155],
      [2, 286],
      [3, 200],
      [94, 5],
      [94, 6],
      [39, 10],
    ],
  },
  {
    id: "mercy",
    title: "الرحمة والمغفرة",
    description: "آيات الرجاء وسعة رحمة الله بالتائبين",
    refs: [
      [39, 53],
      [7, 156],
      [21, 107],
      [4, 110],
      [11, 90],
      [6, 54],
    ],
  },
  {
    id: "dua",
    title: "الذكر والدعاء",
    description: "أدعية قرآنية وفضل ذكر الله تعالى",
    refs: [
      [2, 152],
      [2, 186],
      [40, 60],
      [3, 8],
      [2, 201],
      [14, 40],
      [13, 28],
    ],
  },
  {
    id: "parents",
    title: "بر الوالدين",
    description: "الأمر بالإحسان إلى الوالدين وخفض الجناح لهما",
    refs: [
      [17, 23],
      [17, 24],
      [31, 14],
      [46, 15],
      [29, 8],
    ],
  },
  {
    id: "rizq",
    title: "الرزق والتوكل والشكر",
    description: "التوكل على الله وشكر النعم وطلب البركة",
    refs: [
      [65, 2],
      [65, 3],
      [14, 7],
      [11, 6],
      [51, 58],
      [29, 60],
    ],
  },
  {
    id: "knowledge",
    title: "العلم والتفكر",
    description: "فضل العلم والتدبر في آيات الله",
    refs: [
      [96, 1],
      [20, 114],
      [39, 9],
      [58, 11],
      [3, 190],
    ],
  },
  {
    id: "ethics",
    title: "الأخلاق والإحسان",
    description: "قواعد المعاملة الطيبة والعدل والصدق",
    refs: [
      [49, 11],
      [49, 12],
      [16, 90],
      [41, 34],
      [3, 134],
      [55, 60],
    ],
  },
];

let normCache = new Map<string, string>();
export function normalizeArabic(s: string): string {
  const hit = normCache.get(s);
  if (hit !== undefined) return hit;
  const canonical = s
    .replace(/وٰة/g, "اة")
    .replace(/وَٰة/g, "اة")
    .replace(/وٰت/g, "ات")
    .replace(/ـٰ/g, "ا")
    .normalize("NFKD")
    .replace(/[\p{M}ـ۞۩]/gu, "")
    .replace(/ٱ/g, "ا")
    .replace(/ى/g, "ي")
    .replace(/صلوة/g, "صلاة")
    .replace(/زكوة/g, "زكاة")
    .replace(/حيوة/g, "حياة")
    .replace(/الرحمان/g, "الرحمن")
    .replace(/\s+/g, " ")
    .toLowerCase()
    .trim();
  if (s.length > 18 && normCache.size < 60000) normCache.set(s, canonical);
  return canonical;
}

export const QuranService = {
  async loadQuran(): Promise<Surah[]> {
    const data = await CacheService.fetchJson<Surah[]>("/quran.json");
    data.forEach((s) =>
      s.verses.forEach((v) => {
        v.name = s.name;
        v.surah = s.id;
      }),
    );
    return data;
  },

  /** Fetch verified Hizb Quarter & Sajda metadata from AlQuran Cloud API (online enrichment) */
  async fetchAyahMetadata(ayahNum: number): Promise<AyahEnrichment | null> {
    try {
      const json = await CacheService.fetchJson<any>(
        `https://api.alquran.cloud/v1/ayah/${ayahNum}/quran-uthmani`,
        {
          persistKey: `ayah-meta-${ayahNum}`,
          timeoutMs: 8000,
          validate: (x) => x?.code === 200 && !!x?.data,
        },
      );
      return {
        hizbQuarter: json.data.hizbQuarter,
        manzil: json.data.manzil,
        ruku: json.data.ruku,
        sajda: Boolean(json.data.sajda),
      };
    } catch {
      return null;
    }
  },

  /** Fetch word-by-word meanings from Quran Foundation / Quran.com public v4 API */
  async fetchWordMeanings(
    surah: number,
    ayah: number,
  ): Promise<WordMeaning[] | null> {
    try {
      const key = `${surah}:${ayah}`;
      const json = await CacheService.fetchJson<any>(
        `https://api.quran.com/api/v4/verses/by_key/${key}?words=true&word_fields=text_uthmani&language=ar`,
        {
          persistKey: `wbw-${key}`,
          timeoutMs: 9000,
          validate: (x) => Array.isArray(x?.verse?.words),
        },
      );
      return json.verse.words
        .filter((w: any) => w.char_type_name === "word")
        .map((w: any) => ({
          id: w.id,
          position: w.position,
          text_uthmani: w.text_uthmani || w.text,
          transliteration: w.transliteration?.text,
          translation: w.translation?.text,
        }));
    } catch {
      return null;
    }
  },

  formatHizbLabel(hizbQuarter?: number): string {
    if (!hizbQuarter || hizbQuarter < 1 || hizbQuarter > 240) return "";
    const hizb = Math.ceil(hizbQuarter / 4);
    const quarter = ((hizbQuarter - 1) % 4);
    const labels = ["", "ربع ", "نصف ", "ثلاثة أرباع "];
    return `${labels[quarter]}الحزب ${hizb}`;
  },
};
