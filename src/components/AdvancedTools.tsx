import { useMemo, useState } from "react";
import {
  Award,
  BookOpen,
  Calculator,
  CalendarDays,
  Check,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  Compass,
  GraduationCap,
  MessageSquareText,
  RotateCcw,
  Send,
  Sparkles,
} from "lucide-react";
import { go, norm, put, toast, useFile, useStore, type Hadith, type Surah, type Verse } from "../data";
import {
  CalendarService,
  DatabaseService,
  HIJRI_OCCASIONS,
  type HifzEntry,
  type KhatmaState,
} from "../services";
import { names } from "../names";

/* ================= 1. KHATMA TRACKER ================= */
export function KhatmaTracker({ verses }: { verses: Verse[] }) {
  const s = useStore();
  const khatma: KhatmaState = s.khatma_progress || {
    active: false,
    days: 30,
    startDate: new Date().toLocaleDateString("sv-SE"),
    completedPages: [],
    dailyTarget: Math.ceil(604 / 30),
  };
  const [daysInput, setDaysInput] = useState(khatma.days || 30);

  const completedSet = useMemo(
    () => new Set<number>(khatma.completedPages || []),
    [khatma.completedPages],
  );
  const doneCount = completedSet.size;
  const pct = Math.round((doneCount / 604) * 100);
  const nextPage =
    Array.from({ length: 604 }, (_, i) => i + 1).find(
      (p) => !completedSet.has(p),
    ) || 604;
  const remainingPages = 604 - doneCount;
  const remainingDays = Math.ceil(remainingPages / Math.max(1, khatma.dailyTarget));

  function startPlan(days: number) {
    const d = Math.max(1, Math.min(365, days));
    DatabaseService.put("khatma_progress", {
      active: true,
      days: d,
      startDate: new Date().toLocaleDateString("sv-SE"),
      completedPages: [],
      dailyTarget: Math.ceil(604 / d),
    });
    toast(`بدأت خطة ختمة ${d} يوماً`);
  }

  function markNextWird() {
    const next = new Set(completedSet);
    let added = 0;
    for (let p = 1; p <= 604 && added < khatma.dailyTarget; p++) {
      if (!next.has(p)) {
        next.add(p);
        added++;
      }
    }
    DatabaseService.put("khatma_progress", {
      ...khatma,
      active: true,
      completedPages: [...next].sort((a, b) => a - b),
    });
    toast(
      next.size >= 604
        ? "مبارك! أتممت الختمة المباركة"
        : `تم تسجيل قراءة ${added} صفحة`,
    );
  }

  function openPageInReader(p: number) {
    const v = verses.find((x) => x.page === p);
    if (v) go("read/" + v.num);
  }

  return (
    <div className="stack">
      <section className="panel stack">
        <div className="between">
          <div>
            <h2>تقدم الختمة القرآنية</h2>
            <small>
              {doneCount} من 604 صفحة ({pct}%) • الورد اليومي: {khatma.dailyTarget}{" "}
              صفحة
            </small>
          </div>
          <span className="kpiBadge">{remainingDays} يوم متبقٍ</span>
        </div>
        <div className="progressTrack">
          <div className="progressFill" style={{ width: `${pct}%` }} />
        </div>
        <div className="tools">
          <button
            className="primary"
            disabled={doneCount >= 604}
            onClick={markNextWird}
          >
            <Check size={17} /> إتمام ورد اليوم ({khatma.dailyTarget} صفحة)
          </button>
          <button onClick={() => openPageInReader(nextPage)}>
            <BookOpen size={17} /> اقرأ الصفحة {nextPage}
          </button>
          <button
            onClick={() => {
              if (confirm("إعادة ضبط تقدم الختمة؟")) startPlan(khatma.days || 30);
            }}
          >
            <RotateCcw size={16} /> إعادة ضبط
          </button>
        </div>
      </section>

      <section className="panel stack">
        <h3>إنشاء أو تعديل خطة الختمة</h3>
        <div className="tools">
          {[7, 15, 30, 60, 90].map((d) => (
            <button
              key={d}
              className={khatma.days === d ? "primary" : ""}
              onClick={() => {
                setDaysInput(d);
                startPlan(d);
              }}
            >
              {d} يوماً ({Math.ceil(604 / d)} ص/يوم)
            </button>
          ))}
        </div>
        <div className="tools">
          <input
            type="number"
            min={1}
            max={365}
            value={daysInput}
            onChange={(e) => setDaysInput(Number(e.target.value))}
            style={{ maxWidth: 140 }}
            aria-label="عدد أيام الختمة"
          />
          <button onClick={() => startPlan(daysInput)}>تطبيق المدة المخصصة</button>
        </div>
      </section>

      <section className="panel stack">
        <h3>سجل الأجزاء (30 جزءاً)</h3>
        <div className="juzGrid">
          {Array.from({ length: 30 }, (_, i) => {
            const juz = i + 1;
            const juzPages = [
              ...new Set(verses.filter((v) => v.juz === juz).map((v) => v.page)),
            ];
            const juzDone = juzPages.every((p) => completedSet.has(p));
            const partial = juzPages.some((p) => completedSet.has(p));
            return (
              <button
                key={juz}
                className={`juzCell ${juzDone ? "done" : partial ? "partial" : ""}`}
                onClick={() => {
                  const next = new Set(completedSet);
                  if (juzDone) juzPages.forEach((p) => next.delete(p));
                  else juzPages.forEach((p) => next.add(p));
                  DatabaseService.put("khatma_progress", {
                    ...khatma,
                    active: true,
                    completedPages: [...next].sort((a, b) => a - b),
                  });
                }}
                title={`تحديد أو إلغاء الجزء ${juz}`}
              >
                <span>جزء {juz}</span>
                {juzDone && <Check size={14} />}
              </button>
            );
          })}
        </div>
      </section>
    </div>
  );
}

/* ================= 2. HIFZ & REVIEW TRACKER ================= */
const HIFZ_LABELS: Record<HifzEntry["status"], string> = {
  new: "جديد",
  learning: "قيد الحفظ",
  memorized: "محفوظ",
  review: "يحتاج مراجعة",
};

export function HifzTracker({ q }: { q: Surah[] }) {
  const s = useStore();
  const progress: Record<string, HifzEntry> = s.hifz_progress || {};
  const [filter, setFilter] = useState<"all" | HifzEntry["status"]>("all");
  const [term, setTerm] = useState("");

  const stats = useMemo(() => {
    const out = { memorized: 0, learning: 0, review: 0, totalReviews: 0 };
    q.forEach((sr) => {
      const e = progress[sr.id];
      if (!e) return;
      if (e.status === "memorized") out.memorized++;
      else if (e.status === "learning") out.learning++;
      else if (e.status === "review") out.review++;
      out.totalReviews += e.reviews || 0;
    });
    return out;
  }, [q, progress]);

  function updateEntry(surahId: number, status: HifzEntry["status"]) {
    const cur = progress[surahId] || { status: "new", reviews: 0 };
    put("hifz_progress", {
      ...progress,
      [surahId]: { ...cur, status },
    });
  }

  function logReview(surahId: number) {
    const cur = progress[surahId] || { status: "memorized", reviews: 0 };
    put("hifz_progress", {
      ...progress,
      [surahId]: {
        ...cur,
        reviews: (cur.reviews || 0) + 1,
        lastReviewed: new Date().toLocaleDateString("sv-SE"),
      },
    });
    toast("تم تسجيل جلسة مراجعة");
  }

  const list = q.filter((sr) => {
    const st = progress[sr.id]?.status || "new";
    if (filter !== "all" && st !== filter) return false;
    return !term || norm(sr.name).includes(norm(term));
  });

  return (
    <div className="stack">
      <div className="daily">
        <div className="panel centered">
          <small>سور محفوظة</small>
          <h2>{stats.memorized} / 114</h2>
        </div>
        <div className="panel centered">
          <small>قيد الحفظ / مراجعة</small>
          <h2>
            {stats.learning} / {stats.review}
          </h2>
        </div>
        <div className="panel centered">
          <small>إجمالي جلسات المراجعة</small>
          <h2>{stats.totalReviews}</h2>
        </div>
      </div>

      <div className="tools">
        {(["all", "memorized", "learning", "review", "new"] as const).map((f) => (
          <button
            key={f}
            className={filter === f ? "primary" : ""}
            onClick={() => setFilter(f)}
          >
            {f === "all" ? "الكل" : HIFZ_LABELS[f]}
          </button>
        ))}
      </div>

      <input
        type="search"
        placeholder="ابحث باسم السورة…"
        value={term}
        onChange={(e) => setTerm(e.target.value)}
      />

      <div className="gridList">
        {list.map((sr) => {
          const e: HifzEntry = progress[sr.id] || { status: "new", reviews: 0 };
          return (
            <div className="panel stack" key={sr.id}>
              <div className="between">
                <button
                  onClick={() => go("read/" + sr.verses[0].num)}
                  style={{ fontWeight: 700 }}
                >
                  {sr.id}. {sr.name}
                </button>
                <small>{sr.verses.length} آية</small>
              </div>
              <div className="tools">
                <select
                  aria-label={`حالة حفظ سورة ${sr.name}`}
                  value={e.status}
                  onChange={(ev) =>
                    updateEntry(sr.id, ev.target.value as HifzEntry["status"])
                  }
                >
                  {Object.entries(HIFZ_LABELS).map(([k, lbl]) => (
                    <option key={k} value={k}>
                      {lbl}
                    </option>
                  ))}
                </select>
                <button onClick={() => logReview(sr.id)}>
                  <CheckCircle2 size={15} /> مراجعة ({e.reviews || 0})
                </button>
              </div>
              {e.lastReviewed && (
                <small>آخر مراجعة: {e.lastReviewed}</small>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
}

/* ================= 3. TAJWEED ACADEMY & QUIZ ================= */
const TAJWEED_LESSONS = [
  {
    title: "أحكام النون الساكنة والتنوين",
    summary: "الأحكام الأربعة الأساسية للنون الساكنة والتنوين عند التقائهما بحروف الهجاء:",
    points: [
      "الإظهار الحلقي: عند حروف الحلق الستة (ء هـ ع ح غ خ)، مثل: (مِنْ خَوْفٍ).",
      "الإدغام: في حروف (يرملون) — بغنة في (ينمو)، وبغير غنة في (ل ر).",
      "الإقلاب: قلب النون الساكنة أو التنوين ميماً مخفاة بغنة عند حرف الباء، مثل: (مِنْ بَعْدِ).",
      "الإخفاء الحقيقي: عند باقي الحروف الخمسة عشر مع غنة بمقدار حركتين.",
    ],
  },
  {
    title: "أحكام الميم الساكنة",
    summary: "للميم الساكنة ثلاثة أحكام بحسب الحرف الذي يليها:",
    points: [
      "الإخفاء الشفوي: إذا جاء بعدها باء (ب)، مثل: (تَرْمِيهِمْ بِحِجَارَةٍ).",
      "الإدغام الشفوي (المثلين الصغير): إذا جاء بعدها ميم متحركة، مثل: (لَهُمْ مَغْفِرَةٌ).",
      "الإظهار الشفوي: عند باقي الحروف الستة والعشرين، ويشتد الحذر عند الواو والفاء.",
    ],
  },
  {
    title: "أحكام القلقلة",
    summary: "اضطراب الصوت عند النطق بالحرف ساكناً في حروف (قُطْبُ جَدّ):",
    points: [
      "القلقلة الصغرى: إذا كان الحرف ساكناً وسط الكلمة أو الكلام، مثل: (يَدْخُلُونَ).",
      "القلقلة الكبرى: إذا كان الحرف موقوفاً عليه في آخر الكلمة، مثل: (الْفَلَقِ).",
    ],
  },
  {
    title: "أحكام المدود",
    summary: "إطالة الصوت بأحد حروف المد الثلاثة (الألف الساكنة المفتوح ما قبلها، الواو المضموم ما قبلها، الياء المكسور ما قبلها):",
    points: [
      "المد الطبيعي (الأصلي): يُمد بمقدار حركتين ولا يتوقف على سبب.",
      "المد المتصل (الواجب): اجتماع حرف المد والهمزة في كلمة واحدة (4–5 حركات عند حفص).",
      "المد المنفصل (الجائز): حرف المد في آخر كلمة والهمزة في أول الكلمة التالية (4–5 حركات من الشاطبية).",
      "المد اللازم: اجتماع حرف المد وسكون أصلي (6 حركات لزوماً).",
    ],
  },
  {
    title: "مخارج الحروف الرئيسية",
    summary: "المخارج العامة التي تتفرع منها مخارج الحروف العربية السبعة عشر على مذهب ابن الجزري:",
    points: [
      "الجوف: مخرج حروف المد الثلاثة (ا و ي).",
      "الحلق: ثلاثة مخارج (أقصاه: ء هـ، وسطه: ع ح، أدناه: غ خ).",
      "اللسان: يخرج منه معظم الحروف الهجائية (18 حرفاً).",
      "الشفتان: (ف، ب، م، و غير المدية).",
      "الخيشوم: مخرج الغنة المصاحبة للنون والميم.",
    ],
  },
];

const TAJWEED_QUIZ = [
  {
    q: "ما حكم النون الساكنة في قوله تعالى: (مِنْ بَعْدِ)؟",
    options: ["إظهار حلقي", "إقلاب", "إدغام بغير غنة", "إخفاء شفوي"],
    answer: 1,
    explain: "الإقلاب هو قلب النون الساكنة أو التنوين ميماً مخفاة بغنة عند حرف الباء.",
  },
  {
    q: "ما الحروف المجموعة في كلمة (يَرْمَلُون)؟",
    options: ["حروف القلقلة", "حروف الإظهار", "حروف الإدغام", "حروف الاستعلاء"],
    answer: 2,
    explain: "حروف الإدغام الستة مجموعة في (يرملون): ينمو بغنة، واللام والراء بغير غنة.",
  },
  {
    q: "أيٌّ من الحروف التالية من حروف القلقلة؟",
    options: ["ف", "د", "س", "م"],
    answer: 1,
    explain: "حروف القلقلة خمسة مجموعة في (قُطْبُ جَدّ)، والدال منها.",
  },
  {
    q: "ما مقدار المد الطبيعي (الأصلي)؟",
    options: ["حركتان", "أربع حركات", "ست حركات", "حركة واحدة"],
    answer: 0,
    explain: "المد الطبيعي يُمد بمقدار حركتين بلا زيادة ولا نقصان.",
  },
  {
    q: "من أي مخرج عام تخرج الغنة؟",
    options: ["الحلق", "الشفتان", "الجوف", "الخيشوم"],
    answer: 3,
    explain: "الخيشوم (أعلى الأنف من الداخل) هو مخرج الغنة.",
  },
];

export function TajweedAcademy() {
  const [tab, setTab] = useState<"lessons" | "quiz">("lessons");
  const [answers, setAnswers] = useState<Record<number, number>>({});
  const score = TAJWEED_QUIZ.filter((it, idx) => answers[idx] === it.answer).length;

  return (
    <div className="stack">
      <div className="tools">
        <button
          className={tab === "lessons" ? "primary" : ""}
          onClick={() => setTab("lessons")}
        >
          <GraduationCap size={17} /> الدروس ومخارج الحروف
        </button>
        <button
          className={tab === "quiz" ? "primary" : ""}
          onClick={() => setTab("quiz")}
        >
          <Award size={17} /> اختبار التجويد التفاعلي
        </button>
      </div>

      {tab === "lessons" && (
        <div className="stack">
          {TAJWEED_LESSONS.map((lesson, idx) => (
            <article className="panel stack" key={lesson.title}>
              <h3>
                {idx + 1}. {lesson.title}
              </h3>
              <p>{lesson.summary}</p>
              <ul className="cleanList">
                {lesson.points.map((pt) => (
                  <li key={pt}>{pt}</li>
                ))}
              </ul>
            </article>
          ))}
          <small>
            ملخص تعليمي مستند إلى قواعد التجويد المعتمدة (المقدمة الجزرية وتحفة
            الأطفال). للتصحيح العملي يُنصح بالتلقي والمشافهة على معلم متقن.
          </small>
        </div>
      )}

      {tab === "quiz" && (
        <div className="stack">
          <div className="panel between">
            <strong>النتيجة الحالية: {score} / {TAJWEED_QUIZ.length}</strong>
            <button onClick={() => setAnswers({})}>
              <RotateCcw size={16} /> إعادة الاختبار
            </button>
          </div>
          {TAJWEED_QUIZ.map((item, idx) => {
            const picked = answers[idx];
            return (
              <div className="panel stack" key={idx}>
                <strong>
                  {idx + 1}. {item.q}
                </strong>
                <div className="tools">
                  {item.options.map((opt, oi) => {
                    const cls =
                      picked === undefined
                        ? ""
                        : oi === item.answer
                          ? "quizCorrect"
                          : picked === oi
                            ? "quizWrong"
                            : "";
                    return (
                      <button
                        key={opt}
                        className={cls}
                        onClick={() => setAnswers({ ...answers, [idx]: oi })}
                      >
                        {opt}
                      </button>
                    );
                  })}
                </div>
                {picked !== undefined && <small>{item.explain}</small>}
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}

/* ================= 4. HIJRI CALENDAR ================= */
const WEEKDAYS = ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"];

export function HijriCalendar() {
  const now = new Date();
  const [view, setView] = useState({ y: now.getFullYear(), m: now.getMonth() });
  const cal = useMemo(
    () => CalendarService.buildGregorianMonth(view.y, view.m),
    [view.y, view.m],
  );

  function shift(delta: number) {
    const d = new Date(view.y, view.m + delta, 1);
    setView({ y: d.getFullYear(), m: d.getMonth() });
  }

  return (
    <div className="stack">
      <section className="panel stack">
        <div className="between">
          <button className="icon" onClick={() => shift(-1)} title="الشهر السابق">
            <ChevronRight />
          </button>
          <div className="centered">
            <h2>{cal.titleHijriRange}</h2>
            <small>{cal.titleGreg}</small>
          </div>
          <button className="icon" onClick={() => shift(1)} title="الشهر التالي">
            <ChevronLeft />
          </button>
        </div>

        <div className="calGrid">
          {WEEKDAYS.map((wd) => (
            <div className="calHead" key={wd}>
              {wd}
            </div>
          ))}
          {Array.from({ length: cal.startWeekday }, (_, i) => (
            <div key={`pad-${i}`} className="calEmpty" />
          ))}
          {cal.days.map((d) => (
            <div
              key={d.gregDay}
              className={`calCell ${d.isToday ? "today" : ""} ${d.occasion ? "occasion" : ""}`}
              title={d.occasion ? `${d.occasion.title}: ${d.occasion.note}` : undefined}
            >
              <strong>{d.hijri.day}</strong>
              <small>{d.gregDay} م</small>
              {d.occasion && <span className="calDot" />}
            </div>
          ))}
        </div>
        <small>
          مبني على تقويم أم القرى الفلكي (Islamic Umm al-Qura). قد يختلف ثبوت
          الهلال بيوم حسب الرؤية الشرعية في كل بلد.
        </small>
      </section>

      <section className="panel stack">
        <h3>
          <CalendarDays size={18} style={{ display: "inline", verticalAlign: "middle" }} />{" "}
          أبرز المناسبات الهجرية
        </h3>
        <div className="gridList">
          {HIJRI_OCCASIONS.map((o) => (
            <div className="panel" key={`${o.month}-${o.day}`}>
              <strong>{o.title}</strong>
              <small style={{ display: "block" }}>
                اليوم {o.day} من الشهر الهجري {o.month}
              </small>
              <small>{o.note}</small>
            </div>
          ))}
        </div>
      </section>
    </div>
  );
}

/* ================= 5. ZAKAT CALCULATOR ================= */
export function ZakatCalculator() {
  const [cash, setCash] = useState(0);
  const [gold24, setGold24] = useState(0);
  const [gold21, setGold21] = useState(0);
  const [gold18, setGold18] = useState(0);
  const [silverG, setSilverG] = useState(0);
  const [investments, setInvestments] = useState(0);
  const [debts, setDebts] = useState(0);
  const [goldPrice, setGoldPrice] = useState(4000);
  const [silverPrice, setSilverPrice] = useState(50);
  const [basis, setBasis] = useState<"gold" | "silver">("gold");

  const pureGoldGrams = gold24 + gold21 * (21 / 24) + gold18 * (18 / 24);
  const goldValue = pureGoldGrams * goldPrice;
  const silverValue = silverG * silverPrice;
  const totalAssets = cash + goldValue + silverValue + investments;
  const netWealth = Math.max(0, totalAssets - debts);
  const nisab = basis === "gold" ? 85 * goldPrice : 595 * silverPrice;
  const eligible = netWealth >= nisab && nisab > 0;
  const zakatDue = eligible ? netWealth * 0.025 : 0;

  return (
    <div className="stack">
      <div className="noticeBox">
        <Calculator size={17} style={{ display: "inline", verticalAlign: "middle" }} />{" "}
        <strong>تنبيه مهم:</strong> هذه حاسبة تقديرية للزكاة (2.5% عند بلوغ النصاب
        وحولان الحول الهجري). أدخل سعر جرام الذهب والفضة الحالي بعملتك المحلية،
        واستشر عالماً موثوقاً في المسائل المركبة (كالأسهم والعقارات والديون المؤجلة).
      </div>

      <section className="panel stack">
        <h3>الأسعار المحلية وأساس النصاب</h3>
        <div className="tools">
          <label className="grow">
            <small>سعر جرام الذهب عيار 24 (بعملتك)</small>
            <input
              type="number"
              min={0}
              value={goldPrice}
              onChange={(e) => setGoldPrice(Number(e.target.value) || 0)}
            />
          </label>
          <label className="grow">
            <small>سعر جرام الفضة (بعملتك)</small>
            <input
              type="number"
              min={0}
              value={silverPrice}
              onChange={(e) => setSilverPrice(Number(e.target.value) || 0)}
            />
          </label>
          <label className="grow">
            <small>أساس حساب النصاب</small>
            <select
              value={basis}
              onChange={(e) => setBasis(e.target.value as "gold" | "silver")}
            >
              <option value="gold">الذهب (85 جرام عيار 24)</option>
              <option value="silver">الفضة (595 جرام)</option>
            </select>
          </label>
        </div>
      </section>

      <section className="panel stack">
        <h3>الأموال والأصول الزكوية</h3>
        <div className="gridList">
          <label>
            <small>النقود والودائع البنكية</small>
            <input
              type="number"
              min={0}
              value={cash}
              onChange={(e) => setCash(Number(e.target.value) || 0)}
            />
          </label>
          <label>
            <small>الذهب عيار 24 (جرام)</small>
            <input
              type="number"
              min={0}
              value={gold24}
              onChange={(e) => setGold24(Number(e.target.value) || 0)}
            />
          </label>
          <label>
            <small>الذهب عيار 21 (جرام)</small>
            <input
              type="number"
              min={0}
              value={gold21}
              onChange={(e) => setGold21(Number(e.target.value) || 0)}
            />
          </label>
          <label>
            <small>الذهب عيار 18 (جرام)</small>
            <input
              type="number"
              min={0}
              value={gold18}
              onChange={(e) => setGold18(Number(e.target.value) || 0)}
            />
          </label>
          <label>
            <small>الفضة (جرام)</small>
            <input
              type="number"
              min={0}
              value={silverG}
              onChange={(e) => setSilverG(Number(e.target.value) || 0)}
            />
          </label>
          <label>
            <small>عروض التجارة / الأسهم الزكوية</small>
            <input
              type="number"
              min={0}
              value={investments}
              onChange={(e) => setInvestments(Number(e.target.value) || 0)}
            />
          </label>
          <label>
            <small>الديون الحالة الواجب سدادها (تُخصم)</small>
            <input
              type="number"
              min={0}
              value={debts}
              onChange={(e) => setDebts(Number(e.target.value) || 0)}
            />
          </label>
        </div>
      </section>

      <section className="panel centered stack">
        <small>صافي الوعاء الزكوي: {netWealth.toLocaleString("ar-EG")}</small>
        <small>قيمة النصاب ({basis === "gold" ? "85 جم ذهب" : "595 جم فضة"}): {nisab.toLocaleString("ar-EG")}</small>
        <h2>
          {eligible
            ? `مقدار الزكاة التقديري (2.5%): ${zakatDue.toLocaleString("ar-EG", { maximumFractionDigits: 2 })}`
            : "المبلغ دون النصاب — لا تجب الزكاة حالياً"}
        </h2>
      </section>
    </div>
  );
}

/* ================= 6. HAJJ & UMRAH GUIDE ================= */
const HAJJ_STEPS = {
  umrah: [
    { id: "u1", title: "الإحرام من الميقات", desc: "الاغتسال، لبس ملابس الإحرام للرجل، نية العمرة، والتلبية: (لبيك اللهم عمرة)." },
    { id: "u2", title: "الطواف بالبيت الحرام (7 أشواط)", desc: "البدء من الحجر الأسود، والاضطباع والرمل في الأشواط الثلاثة الأولى للرجل." },
    { id: "u3", title: "صلاة ركعتين خلف مقام إبراهيم", desc: "إن تيسر، أو في أي مكان من المسجد الحرام، مع الشرب من ماء زمزم." },
    { id: "u4", title: "السعي بين الصفا والمروة (7 أشواط)", desc: "البدء بالصفا والختم بالمروة، وقراءة قوله تعالى: ﴿إِنَّ الصَّفَا وَالْمَرْوَةَ مِن شَعَائِرِ اللَّهِ﴾." },
    { id: "u5", title: "الحلق أو التقصير", desc: "الحلق أو التقصير للرجل (والحلق أفضل)، وتقصير المرأة قدر أنملة من أطراف شعرها." },
  ],
  hajj: [
    { id: "h1", title: "يوم التروية (8 ذي الحجة)", desc: "الإحرام بالحج للمتمتع، والتوجه إلى منى والمبيت بها، وصلاة الظهر والعصر والمغرب والعشاء قصراً للرباعية." },
    { id: "h2", title: "يوم عرفة (9 ذي الحجة)", desc: "التوجه إلى عرفة، صلاة الظهر والعصر جمعاً وقصراً، والوقوف بعرفة والاجتهاد في الدعاء حتى الغروب." },
    { id: "h3", title: "المبيت بمزدلفة", desc: "الإفاضة إلى مزدلفة بعد الغروب، صلاة المغرب والعشاء جمعاً وقصراً، والمبيت بها حتى الفجر." },
    { id: "h4", title: "يوم النحر (10 ذي الحجة)", desc: "رمي جمرة العقبة بسبع حصيات، ذبح الهدي للمتمتع والقارن، الحلق أو التقصير، وطواف الإفاضة والسعي." },
    { id: "h5", title: "أيام التشريق (11، 12، 13 ذي الحجة)", desc: "المبيت بمنى، ورمي الجمرات الثلاث بعد الزوال (الصغرى ثم الوسطى ثم العقبة)، ويجوز التعجل في الثاني عشر." },
    { id: "h6", title: "طواف الوداع", desc: "آخر عهد الحاج بالبيت قبل السفر (وتُعفى منه الحائض والنفساء)." },
  ],
};

export function HajjUmrahGuide() {
  const s = useStore();
  const [mode, setMode] = useState<"umrah" | "hajj">("umrah");
  const checked: Record<string, boolean> = s.user_preferences?.hajjChecklist || {};

  function toggleStep(id: string) {
    put("user_preferences", {
      ...s.user_preferences,
      hajjChecklist: { ...checked, [id]: !checked[id] },
    });
  }

  const list = HAJJ_STEPS[mode];
  return (
    <div className="stack">
      <div className="tools">
        <button
          className={mode === "umrah" ? "primary" : ""}
          onClick={() => setMode("umrah")}
        >
          <Compass size={17} /> مناسك العمرة
        </button>
        <button
          className={mode === "hajj" ? "primary" : ""}
          onClick={() => setMode("hajj")}
        >
          <Compass size={17} /> مناسك الحج
        </button>
      </div>
      <div className="stack">
        {list.map((step, i) => {
          const done = !!checked[step.id];
          return (
            <button
              key={step.id}
              className={`panel between ${done ? "doneCard" : ""}`}
              onClick={() => toggleStep(step.id)}
            >
              <div>
                <h3>
                  {i + 1}. {step.title}
                </h3>
                <p>{step.desc}</p>
              </div>
              <CheckCircle2
                size={24}
                color={done ? "var(--main)" : "var(--muted)"}
                fill={done ? "var(--soft)" : "none"}
              />
            </button>
          );
        })}
      </div>
      <small>
        دليل مختصر للاستئناس (المرجع: صفة حجة النبي ﷺ من صحيح مسلم حديث جابر رضي
        الله عنه). تُحفظ قائمة المتابعة محلياً على جهازك.
      </small>
    </div>
  );
}

/* ================= 7. GROUNDED ISLAMIC ASSISTANT ================= */
interface AssistantHit {
  source: string;
  title: string;
  text: string;
  route: string;
}

export function IslamicAssistant({ verses }: { verses: Verse[] }) {
  const [question, setQuestion] = useState("");
  const [submitted, setSubmitted] = useState("");
  const bukhari = useFile<Hadith[]>(submitted ? "/bukhari.json" : "");
  const muslim = useFile<Hadith[]>(submitted ? "/muslim.json" : "");

  const hits = useMemo<AssistantHit[]>(() => {
    const qNorm = norm(submitted);
    if (!qNorm || qNorm.length < 2) return [];
    const tokens = qNorm
      .split(/\s+/)
      .filter((w) => w.length >= 2 && !["ما", "هو", "هي", "في", "عن", "من", "على", "حكم", "كيف", "معنى", "فضل", "ايه", "آية", "حديث"].includes(w));
    const searchTerms = tokens.length ? tokens : [qNorm];

    const results: AssistantHit[] = [];

    for (const v of verses) {
      const vn = norm(v.text);
      if (searchTerms.every((t) => vn.includes(t))) {
        results.push({
          source: "القرآن الكريم",
          title: `سورة ${v.name} • الآية ${v.id} (صفحة ${v.page})`,
          text: v.text,
          route: `read/${v.num}/explain`,
        });
        if (results.length >= 5) break;
      }
    }

    const searchHadith = (arr: Hadith[] | undefined, bookName: string, bookIdx: number) => {
      if (!arr) return;
      let count = 0;
      for (const [id, , text, ar] of arr) {
        const hn = norm(text);
        if (searchTerms.every((t) => hn.includes(t))) {
          results.push({
            source: bookName,
            title: `${bookName} • حديث رقم ${ar || id}`,
            text: text.slice(0, 320) + (text.length > 320 ? "…" : ""),
            route: `hadith/${bookIdx}//${id}`,
          });
          count++;
          if (count >= 3) break;
        }
      }
    };

    searchHadith(bukhari.data, "صحيح البخاري", 0);
    searchHadith(muslim.data, "صحيح مسلم", 1);

    for (let i = 0; i < names.length; i++) {
      const [name, meaning] = names[i];
      const nn = norm(name + " " + meaning);
      if (searchTerms.every((t) => nn.includes(t))) {
        results.push({
          source: "أسماء الله الحسنى",
          title: name,
          text: meaning,
          route: `names/${i}`,
        });
        if (results.length >= 12) break;
      }
    }

    return results;
  }, [submitted, verses, bukhari.data, muslim.data]);

  function ask(text: string) {
    const clean = text.trim();
    if (!clean) return;
    setQuestion(clean);
    setSubmitted(clean);
  }

  return (
    <div className="stack">
      <div className="noticeBox">
        <Sparkles size={17} style={{ display: "inline", verticalAlign: "middle" }} />{" "}
        <strong>المساعد البحثي الموثق:</strong> يبحث مباشرة داخل النصوص المعتمدة
        المحفوظة في التطبيق (القرآن الكريم، صحيح البخاري، صحيح مسلم، أسماء الله
        الحسنى) ويعرض الدليل مع المصدر والرقم. <strong>هذا المساعد لا يصدر فتاوى
        شرعية مستقلة</strong>؛ يرجى الرجوع إلى العلماء والمؤسسات الإفتائية المعتمدة
        في الأحكام التفصيلية.
      </div>

      <form
        className="panel tools"
        onSubmit={(e) => {
          e.preventDefault();
          ask(question);
        }}
      >
        <input
          className="grow"
          placeholder="اسأل عن موضوع أو كلمة: مثال (النية، الصبر، بر الوالدين، الصدقة)…"
          value={question}
          onChange={(e) => setQuestion(e.target.value)}
        />
        <button className="primary" type="submit">
          <Send size={16} /> بحث بالأدلة
        </button>
      </form>

      <div className="tools">
        {["الصبر", "النيات", "بر الوالدين", "الرحمة", "الدعاء", "الصدقة"].map(
          (chip) => (
            <button key={chip} onClick={() => ask(chip)}>
              {chip}
            </button>
          ),
        )}
      </div>

      {submitted && (
        <div className="stack">
          <div className="between">
            <h3>
              <MessageSquareText
                size={18}
                style={{ display: "inline", verticalAlign: "middle" }}
              />{" "}
              نتائج الأدلة حول «{submitted}»
            </h3>
            <small>{hits.length} نتيجة موثقة</small>
          </div>
          {!bukhari.data || !muslim.data ? (
            <small>جارٍ فحص الصحيحين…</small>
          ) : null}
          {hits.map((hit, idx) => (
            <button
              className="panel stack"
              key={idx}
              onClick={() => go(hit.route)}
            >
              <div className="between">
                <span className="tag">{hit.source}</span>
                <small>{hit.title}</small>
              </div>
              <p className="naskh">{hit.text}</p>
            </button>
          ))}
          {submitted && bukhari.data && muslim.data && !hits.length && (
            <div className="panel centered">
              لم يُعثر على نص مطابق تماماً لكل الكلمات. جرّب كلمة مفتاحية أقصر أو
              استخدم البحث الشامل.
            </div>
          )}
        </div>
      )}
    </div>
  );
}
