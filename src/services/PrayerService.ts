import { CalculationMethod, Coordinates, Madhab, PrayerTimes } from "adhan";
import { CacheService } from "./CacheService";

export type CityTuple = [string, number, number, string];

export const CITIES: CityTuple[] = [
  ["مكة المكرمة", 21.3891, 39.8579, "Asia/Riyadh"],
  ["المدينة المنورة", 24.4672, 39.6112, "Asia/Riyadh"],
  ["الرياض", 24.7136, 46.6753, "Asia/Riyadh"],
  ["جدة", 21.4858, 39.1925, "Asia/Riyadh"],
  ["الدمام", 26.4207, 50.0888, "Asia/Riyadh"],
  ["القاهرة", 30.0444, 31.2357, "Africa/Cairo"],
  ["بنها", 30.466, 31.1848, "Africa/Cairo"],
  ["الجيزة", 30.0131, 31.2089, "Africa/Cairo"],
  ["الإسكندرية", 31.2001, 29.9187, "Africa/Cairo"],
  ["طنطا", 30.7865, 31.0004, "Africa/Cairo"],
  ["الزقازيق", 30.5877, 31.502, "Africa/Cairo"],
  ["المنصورة", 31.0409, 31.3785, "Africa/Cairo"],
  ["أسيوط", 27.1809, 31.1837, "Africa/Cairo"],
  ["أسوان", 24.0889, 32.8998, "Africa/Cairo"],
  ["القدس", 31.7683, 35.2137, "Asia/Jerusalem"],
  ["عمّان", 31.9539, 35.9106, "Asia/Amman"],
  ["بغداد", 33.3152, 44.3661, "Asia/Baghdad"],
  ["دمشق", 33.5138, 36.2765, "Asia/Damascus"],
  ["بيروت", 33.8938, 35.5018, "Asia/Beirut"],
  ["دبي", 25.2048, 55.2708, "Asia/Dubai"],
  ["أبو ظبي", 24.4539, 54.3773, "Asia/Dubai"],
  ["الكويت", 29.3759, 47.9774, "Asia/Kuwait"],
  ["المنامة", 26.2285, 50.586, "Asia/Bahrain"],
  ["الدوحة", 25.2854, 51.531, "Asia/Qatar"],
  ["مسقط", 23.588, 58.3829, "Asia/Muscat"],
  ["صنعاء", 15.3694, 44.191, "Asia/Aden"],
  ["الخرطوم", 15.5007, 32.5599, "Africa/Khartoum"],
  ["الرباط", 34.0209, -6.8416, "Africa/Casablanca"],
  ["الدار البيضاء", 33.5731, -7.5898, "Africa/Casablanca"],
  ["تونس", 36.8065, 10.1815, "Africa/Tunis"],
  ["الجزائر", 36.7538, 3.0588, "Africa/Algiers"],
  ["طرابلس", 32.8872, 13.1913, "Africa/Tripoli"],
  ["إسطنبول", 41.0082, 28.9784, "Europe/Istanbul"],
  ["لندن", 51.5072, -0.1276, "Europe/London"],
  ["باريس", 48.8566, 2.3522, "Europe/Paris"],
  ["نيويورك", 40.7128, -74.006, "America/New_York"],
];

export const CALC_METHODS = {
  UmmAlQura: { label: "أم القرى", aladhanId: 4 },
  Egyptian: { label: "الهيئة المصرية للمساحة", aladhanId: 5 },
  MuslimWorldLeague: { label: "رابطة العالم الإسلامي", aladhanId: 3 },
  Dubai: { label: "دبي", aladhanId: 16 },
  Kuwait: { label: "الكويت", aladhanId: 9 },
  Qatar: { label: "قطر", aladhanId: 10 },
  Karachi: { label: "جامعة كراتشي", aladhanId: 1 },
  NorthAmerica: { label: "أمريكا الشمالية (ISNA)", aladhanId: 2 },
} as const;

export type CalcMethodKey = keyof typeof CALC_METHODS;
export type AsrMadhabKey = "Shafi" | "Hanafi";

export const PrayerService = {
  cities: CITIES,
  methods: CALC_METHODS,

  calculateLocal(
    city: CityTuple,
    date: Date,
    method: CalcMethodKey,
    madhab: AsrMadhabKey,
  ) {
    const safeMethod = (
      method && method in CalculationMethod ? method : "UmmAlQura"
    ) as CalcMethodKey;
    const calc = (offsetDays: number) => {
      const at = new Date(date);
      at.setDate(at.getDate() + offsetDays);
      const params = CalculationMethod[safeMethod]();
      params.madhab = madhab === "Hanafi" ? Madhab.Hanafi : Madhab.Shafi;
      try {
        if (
          safeMethod === "UmmAlQura" &&
          Number(
            at.toLocaleString("en-u-ca-islamic-umalqura", { month: "numeric" }),
          ) === 9
        ) {
          params.ishaInterval = 120;
        }
      } catch {
        // ignore if calendar locale unavailable
      }
      return new PrayerTimes(new Coordinates(city[1], city[2]), at, params);
    };
    const p = calc(0);
    return {
      times: [p.fajr, p.sunrise, p.dhuhr, p.asr, p.maghrib, p.isha],
      tomorrowFajr: calc(1).fajr,
      source: "Adhan JS (حساب فلكي محلي بدون إنترنت)",
    };
  },

  async fetchAlAdhanTimings(
    city: CityTuple,
    date: Date,
    method: CalcMethodKey,
    madhab: AsrMadhabKey,
  ): Promise<{ times: string[]; hijriLabel: string; source: string } | null> {
    try {
      const dd = String(date.getDate()).padStart(2, "0");
      const mm = String(date.getMonth() + 1).padStart(2, "0");
      const yyyy = date.getFullYear();
      const mId = CALC_METHODS[method].aladhanId;
      const school = madhab === "Hanafi" ? 1 : 0;
      const url = `https://api.aladhan.com/v1/timings/${dd}-${mm}-${yyyy}?latitude=${city[1]}&longitude=${city[2]}&method=${mId}&school=${school}`;
      const json = await CacheService.fetchJson<any>(url, {
        timeoutMs: 9000,
        validate: (x) => x?.code === 200 && !!x?.data?.timings,
      });
      const t = json.data.timings;
      const h = json.data.date?.hijri;
      return {
        times: [t.Fajr, t.Sunrise, t.Dhuhr, t.Asr, t.Maghrib, t.Isha],
        hijriLabel: h ? `${h.day} ${h.month?.ar || ""} ${h.year} هـ` : "",
        source: "AlAdhan API (مباشر)",
      };
    } catch {
      return null;
    }
  },
};
