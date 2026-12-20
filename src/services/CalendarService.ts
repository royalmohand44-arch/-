export interface HijriOccasion {
  month: number; // 1-12 Hijri
  day: number;
  title: string;
  note: string;
}

export const HIJRI_OCCASIONS: HijriOccasion[] = [
  { month: 1, day: 1, title: "رأس السنة الهجرية", note: "بداية العام الهجري" },
  { month: 1, day: 10, title: "يوم عاشوراء", note: "يُستحب صيامه مع يوم قبله أو بعده" },
  { month: 7, day: 1, title: "بداية شهر رجب", note: "أحد الأشهر الحرم" },
  { month: 8, day: 1, title: "بداية شهر شعبان", note: "شهر الإكثار من الصيام قبل رمضان" },
  { month: 9, day: 1, title: "بداية شهر رمضان المبارك", note: "ثبوت الرؤية يختلف حسب البلد" },
  { month: 9, day: 21, title: "بداية العشر الأواخر", note: "تُتحرّى فيها ليلة القدر" },
  { month: 10, day: 1, title: "عيد الفطر المبارك", note: "يوم فرح وشكر بعد رمضان" },
  { month: 12, day: 1, title: "بداية عشر ذي الحجة", note: "أيام العمل الصالح العظيمة" },
  { month: 12, day: 9, title: "يوم عرفة", note: "أعظم أيام الحج ويُستحب صيامه لغير الحاج" },
  { month: 12, day: 10, title: "عيد الأضحى المبارك", note: "يوم النحر" },
];

export interface HijriParts {
  day: number;
  month: number;
  year: number;
  monthName: string;
}

export function getHijriParts(date: Date): HijriParts {
  try {
    const numFmt = new Intl.DateTimeFormat("en-u-ca-islamic-umalqura", {
      day: "numeric",
      month: "numeric",
      year: "numeric",
    });
    const parts = numFmt.formatToParts(date);
    const day = Number(parts.find((p) => p.type === "day")?.value || 1);
    const month = Number(parts.find((p) => p.type === "month")?.value || 1);
    const year = Number(parts.find((p) => p.type === "year")?.value || 1448);
    const monthName = new Intl.DateTimeFormat("ar-EG-u-ca-islamic-umalqura", {
      month: "long",
    }).format(date);
    return { day, month, year, monthName };
  } catch {
    return {
      day: date.getDate(),
      month: date.getMonth() + 1,
      year: date.getFullYear(),
      monthName: "",
    };
  }
}

export interface CalendarDay {
  date: Date;
  gregDay: number;
  hijri: HijriParts;
  isToday: boolean;
  occasion?: HijriOccasion;
}

export const CalendarService = {
  occasions: HIJRI_OCCASIONS,

  getHijriParts,

  formatDualDate(date: Date): { hijri: string; gregorian: string } {
    const WEEKDAYS = [
      "الأحد",
      "الاثنين",
      "الثلاثاء",
      "الأربعاء",
      "الخميس",
      "الجمعة",
      "السبت",
    ];
    const GREG_MONTHS = [
      "يناير",
      "فبراير",
      "مارس",
      "أبريل",
      "مايو",
      "يونيو",
      "يوليو",
      "أغسطس",
      "سبتمبر",
      "أكتوبر",
      "نوفمبر",
      "ديسمبر",
    ];
    const HIJRI_MONTHS = [
      "محرم",
      "صفر",
      "ربيع الأول",
      "ربيع الآخر",
      "جمادى الأولى",
      "جمادى الآخرة",
      "رجب",
      "شعبان",
      "رمضان",
      "شوال",
      "ذو القعدة",
      "ذو الحجة",
    ];

    const wd = WEEKDAYS[date.getDay()] || "";
    const gregorian = `${wd} ${date.getDate()} ${GREG_MONTHS[date.getMonth()]} ${date.getFullYear()}`;
    const hp = getHijriParts(date);
    const hMonth = HIJRI_MONTHS[hp.month - 1] || hp.monthName;
    const hijri = `${hp.day} ${hMonth} ${hp.year} هـ`;
    return { hijri, gregorian };
  },

  buildGregorianMonth(year: number, monthIndex: number): {
    startWeekday: number; // 0 = Sun ... 6 = Sat
    days: CalendarDay[];
    titleGreg: string;
    titleHijriRange: string;
  } {
    const todayStr = new Date().toLocaleDateString("sv-SE");
    const first = new Date(year, monthIndex, 1, 12);
    const totalDays = new Date(year, monthIndex + 1, 0).getDate();
    const days: CalendarDay[] = [];

    for (let d = 1; d <= totalDays; d++) {
      const date = new Date(year, monthIndex, d, 12);
      const hijri = getHijriParts(date);
      const occasion = HIJRI_OCCASIONS.find(
        (o) => o.month === hijri.month && o.day === hijri.day,
      );
      days.push({
        date,
        gregDay: d,
        hijri,
        isToday: date.toLocaleDateString("sv-SE") === todayStr,
        occasion,
      });
    }

    const titleGreg = first.toLocaleDateString("ar-EG-u-nu-latn", {
      month: "long",
      year: "numeric",
    });
    const firstH = days[0].hijri;
    const lastH = days[days.length - 1].hijri;
    const titleHijriRange =
      firstH.monthName === lastH.monthName
        ? `${firstH.monthName} ${firstH.year} هـ`
        : `${firstH.monthName} - ${lastH.monthName} ${lastH.year} هـ`;

    return {
      startWeekday: first.getDay(),
      days,
      titleGreg,
      titleHijriRange,
    };
  },
};
