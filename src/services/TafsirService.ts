import { CacheService } from "./CacheService";
import type { Verse } from "./QuranService";

export const ALQURAN_CLOUD_API = "https://api.alquran.cloud/v1/";
export const QURANENC_API = "https://quranenc.com/api/v1/translation/aya/";

export interface TafsirEdition {
  id: string;
  label: string;
  source: "alquran.cloud" | "quranenc";
  lang: "ar" | "en";
  author: string;
}

export const TAFSIR_EDITIONS: TafsirEdition[] = [
  {
    id: "ar.muyassar",
    label: "التفسير الميسر",
    source: "alquran.cloud",
    lang: "ar",
    author: "نخبة من علماء التفسير (مجمع الملك فهد)",
  },
  {
    id: "ar.jalalayn",
    label: "تفسير الجلالين",
    source: "alquran.cloud",
    lang: "ar",
    author: "جلال الدين المحلي والسيوطي",
  },
  {
    id: "arabic_mokhtasar",
    label: "المختصر في التفسير",
    source: "quranenc",
    lang: "ar",
    author: "مركز تفسير للدراسات القرآنية (QuranEnc)",
  },
  {
    id: "english_saheeh",
    label: "English — Saheeh International",
    source: "quranenc",
    lang: "en",
    author: "Saheeh International (QuranEnc)",
  },
  {
    id: "en.sahih",
    label: "English — Saheeh International (AlQuran Cloud)",
    source: "alquran.cloud",
    lang: "en",
    author: "Saheeh International",
  },
  {
    id: "en.asad",
    label: "English — Muhammad Asad",
    source: "alquran.cloud",
    lang: "en",
    author: "Muhammad Asad",
  },
];

export interface TafsirResult {
  text: string;
  sourceLabel: string;
  author: string;
  editionId: string;
  dir: "rtl" | "ltr";
}

export const TafsirService = {
  editions: TAFSIR_EDITIONS,

  async fetchAyah(v: Verse, editionId: string): Promise<TafsirResult> {
    const edition =
      TAFSIR_EDITIONS.find((e) => e.id === editionId) || TAFSIR_EDITIONS[0];

    if (edition.source === "quranenc") {
      const url = `${QURANENC_API}${edition.id}/${v.surah}/${v.id}`;
      const json = await CacheService.fetchJson<any>(url, {
        persistKey: `qenc-${edition.id}-${v.surah}-${v.id}`,
        timeoutMs: 12000,
        validate: (x) => Boolean(x?.result?.translation),
      });
      return {
        text: json.result.translation,
        sourceLabel: `QuranEnc • ${edition.label}`,
        author: edition.author,
        editionId: edition.id,
        dir: edition.lang === "ar" ? "rtl" : "ltr",
      };
    }

    // AlQuran Cloud with surah fallback
    try {
      const json = await CacheService.fetchJson<any>(
        `${ALQURAN_CLOUD_API}ayah/${v.num}/${edition.id}`,
        {
          persistKey: `aqc-${edition.id}-${v.num}`,
          timeoutMs: 12000,
          validate: (x) => x?.code === 200 && x?.data?.number === v.num,
        },
      );
      return {
        text: json.data.text,
        sourceLabel: `AlQuran Cloud • ${edition.label}`,
        author: edition.author,
        editionId: edition.id,
        dir: edition.lang === "ar" ? "rtl" : "ltr",
      };
    } catch {
      const fallback = await CacheService.fetchJson<any>(
        `${ALQURAN_CLOUD_API}surah/${v.surah}/${edition.id}`,
        {
          timeoutMs: 14000,
          validate: (x) => x?.code === 200 && Array.isArray(x?.data?.ayahs),
        },
      );
      const match = fallback.data.ayahs.find(
        (x: any) => x.number === v.num,
      );
      if (!match?.text) throw new Error("لم يتم العثور على تفسير الآية");
      return {
        text: match.text,
        sourceLabel: `AlQuran Cloud • ${edition.label}`,
        author: edition.author,
        editionId: edition.id,
        dir: edition.lang === "ar" ? "rtl" : "ltr",
      };
    }
  },
};
