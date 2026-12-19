import { CacheService } from "./CacheService";
import type { Verse } from "./QuranService";

export type ZikrItem = {
  type: number;
  count: number;
  content: string;
  source: string;
};

export type HisnItem = ZikrItem & { name: string };

// Verified chapter indices inside public/hisn.json
export const FOOD_HISN_INDICES = [69, 70, 71, 73, 74];
export const TRAVEL_HISN_INDICES = [95, 96, 99, 100, 101, 102, 103, 104, 105];

export const ADHKAR_GROUPS = [
  "الصباح",
  "المساء",
  "النوم",
  "الاستيقاظ",
  "الصلاة",
  "بعد الصلاة",
  "أدعية قرآنية",
  "أدعية نبوية",
  "الطعام",
  "السفر",
] as const;

export const EXTRA_ADHKAR: ZikrItem[] = [
  [3, "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا", "البخاري 6324", 1],
  [3, "سُبْحَانَ اللَّهِ", "البخاري 5361", 33],
  [3, "الْحَمْدُ لِلَّهِ", "البخاري 5361", 33],
  [3, "اللَّهُ أَكْبَرُ", "البخاري 5361", 34],
  [
    4,
    "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ",
    "البخاري 6324",
    1,
  ],
  [5, "سُبْحَانَ رَبِّيَ الْعَظِيمِ", "الركوع • مسلم 772", 1],
  [5, "سُبْحَانَ رَبِّيَ الأَعْلَى", "السجود • مسلم 772", 1],
  [6, "أَسْتَغْفِرُ اللَّهَ", "مسلم 591", 3],
  [
    6,
    "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ",
    "مسلم 591",
    1,
  ],
  [6, "سُبْحَانَ اللَّهِ", "مسلم 597", 33],
  [6, "الْحَمْدُ لِلَّهِ", "مسلم 597", 33],
  [6, "اللَّهُ أَكْبَرُ", "مسلم 597", 33],
  [
    6,
    "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
    "مسلم 597",
    1,
  ],
  [
    8,
    "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى",
    "مسلم 2721",
    1,
  ],
  [
    8,
    "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي",
    "الترمذي 3513",
    1,
  ],
].map(([type, content, source, count]) => ({
  type: +type,
  content: String(content),
  source: String(source),
  count: Number(count) || 1,
}));

export const AdhkarService = {
  groups: ADHKAR_GROUPS,
  extra: EXTRA_ADHKAR,

  async loadAdhkar(): Promise<ZikrItem[]> {
    return CacheService.fetchJson<ZikrItem[]>("/adhkar.json");
  },

  async loadHisn(): Promise<HisnItem[]> {
    return CacheService.fetchJson<HisnItem[]>("/hisn.json");
  },

  buildQuranicDuas(verses: Verse[]): ZikrItem[] {
    return verses
      .filter(
        (v) =>
          (v.surah === 3 && [8, 9, 16, 53, 147, 194].includes(v.id)) ||
          (v.surah === 14 && [40, 41].includes(v.id)) ||
          (v.surah === 2 && [201, 286].includes(v.id)),
      )
      .map((v) => ({
        type: 7,
        source: `القرآن الكريم • ${v.name} : ${v.id}`,
        content: v.text,
        count: 1,
      }));
  },

  getHisnChapters(hisn?: HisnItem[]): string[] {
    return [...new Set((hisn || []).map((x) => x.name))];
  },

  filterHisnByIndices(hisn: HisnItem[] | undefined, indices: number[]): HisnItem[] {
    if (!hisn?.length) return [];
    const chapters = AdhkarService.getHisnChapters(hisn);
    const chosen = new Set(indices.map((i) => chapters[i]).filter(Boolean));
    return hisn.filter((item) => chosen.has(item.name));
  },
};
