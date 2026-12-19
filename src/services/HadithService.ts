import { CacheService } from "./CacheService";

export type HadithTuple = [number, number, string, string | number | null];

export interface HadithBookMeta {
  id: number;
  name: string;
  shortName: string;
  author: string;
  sourceUrl: string;
  offline: boolean;
  gradeNote: string;
  editionSlug: string;
}

export const HADITH_BOOKS: HadithBookMeta[] = [
  {
    id: 0,
    name: "صحيح البخاري",
    shortName: "البخاري",
    author: "الإمام محمد بن إسماعيل البخاري",
    sourceUrl: "/bukhari.json",
    offline: true,
    gradeNote: "متفق على صحته (أحد الصحيحين)",
    editionSlug: "ara-bukhari",
  },
  {
    id: 1,
    name: "صحيح مسلم",
    shortName: "مسلم",
    author: "الإمام مسلم بن الحجاج النيسابوري",
    sourceUrl: "/muslim.json",
    offline: true,
    gradeNote: "متفق على صحته (أحد الصحيحين)",
    editionSlug: "ara-muslim",
  },
  {
    id: 2,
    name: "سنن أبي داود",
    shortName: "أبو داود",
    author: "الإمام أبو داود السجستاني",
    sourceUrl:
      "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-abudawud.min.json",
    offline: false,
    gradeNote: "يحتاج تحققاً من درجة كل حديث في كتب التخريج (لم يرفق حكم مستقل في هذا المصدر)",
    editionSlug: "ara-abudawud",
  },
  {
    id: 3,
    name: "جامع الترمذي",
    shortName: "الترمذي",
    author: "الإمام أبو عيسى الترمذي",
    sourceUrl:
      "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-tirmidhi.min.json",
    offline: false,
    gradeNote: "يحتاج تحققاً من درجة كل حديث في كتب التخريج (لم يرفق حكم مستقل في هذا المصدر)",
    editionSlug: "ara-tirmidhi",
  },
  {
    id: 4,
    name: "سنن النسائي",
    shortName: "النسائي",
    author: "الإمام أحمد بن شعيب النسائي",
    sourceUrl:
      "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-nasai.min.json",
    offline: false,
    gradeNote: "يحتاج تحققاً من درجة كل حديث في كتب التخريج (لم يرفق حكم مستقل في هذا المصدر)",
    editionSlug: "ara-nasai",
  },
  {
    id: 5,
    name: "سنن ابن ماجه",
    shortName: "ابن ماجه",
    author: "الإمام محمد بن يزيد ابن ماجه",
    sourceUrl:
      "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-ibnmajah.min.json",
    offline: false,
    gradeNote: "يحتاج تحققاً من درجة كل حديث في كتب التخريج (لم يرفق حكم مستقل في هذا المصدر)",
    editionSlug: "ara-ibnmajah",
  },
];

export const HADITH_TOPICS: string[][] = [
  "|بدء الوحي|الإيمان|العلم|الوضوء|الغسل|الحيض|التيمم|الصلاة|مواقيت الصلاة|الأذان|الجمعة|صلاة الخوف|العيدين|الوتر|الاستسقاء|الكسوف|سجود القرآن|تقصير الصلاة|التهجد|فضل الصلاة في المسجدين|العمل في الصلاة|السهو|الجنائز|الزكاة|الحج|العمرة|المحصر|جزاء الصيد|فضائل المدينة|الصوم|التراويح|ليلة القدر|الاعتكاف|البيوع|السلم|الشفعة|الإجارة|الحوالات|الكفالة|الوكالة|المزارعة|المساقاة|الاستقراض|الخصومات|اللقطة|المظالم|الشركة|الرهن|العتق|المكاتب|الهبة|الشهادات|الصلح|الشروط|الوصايا|الجهاد|الخمس|الجزية|بدء الخلق|أحاديث الأنبياء|المناقب|فضائل الصحابة|مناقب الأنصار|المغازي|التفسير|فضائل القرآن|النكاح|الطلاق|النفقات|الأطعمة|العقيقة|الذبائح والصيد|الأضاحي|الأشربة|المرضى|الطب|اللباس|الأدب|الاستئذان|الدعوات|الرقاق|القدر|الأيمان والنذور|الكفارات|الفرائض|الحدود|الديات|استتابة المرتدين|الإكراه|الحيل|التعبير|الفتن|الأحكام|التمني|أخبار الآحاد|الاعتصام بالكتاب والسنة|التوحيد",
  "المقدمة|الإيمان|الطهارة|الحيض|الصلاة|المساجد|صلاة المسافرين|الجمعة|العيدين|الاستسقاء|الكسوف|الجنائز|الزكاة|الصيام|الاعتكاف|الحج|النكاح|الرضاع|الطلاق|اللعان|العتق|البيوع|المساقاة|الفرائض|الهبات|الوصية|النذر|الأيمان|القسامة|الحدود|الأقضية|اللقطة|الجهاد|الإمارة|الصيد والذبائح|الأضاحي|الأشربة|اللباس والزينة|الآداب|السلام|الألفاظ من الأدب|الشعر|الرؤيا|الفضائل|فضائل الصحابة|البر والصلة|القدر|العلم|الذكر والدعاء|الرقاق|التوبة|صفات المنافقين|صفة القيامة|الجنة|الفتن|الزهد|التفسير",
].map((x) => x.split("|"));

export const HadithService = {
  books: HADITH_BOOKS,
  topics: HADITH_TOPICS,

  async loadBook(bookIndex: number): Promise<HadithTuple[]> {
    const meta = HADITH_BOOKS[bookIndex] || HADITH_BOOKS[0];
    if (meta.offline) {
      return CacheService.fetchJson<HadithTuple[]>(meta.sourceUrl);
    }
    const raw = await CacheService.fetchJson<any>(meta.sourceUrl, {
      timeoutMs: 25000,
      validate: (x) => Array.isArray(x?.hadiths),
    });
    return raw.hadiths
      .filter((h: any) => h?.text && String(h.text).trim().length > 0)
      .map((h: any) => [
        Number(h.hadithnumber) || 0,
        Number(h.reference?.book) || 0,
        String(h.text).trim(),
        h.reference?.hadith ?? null,
      ]);
  },
};
