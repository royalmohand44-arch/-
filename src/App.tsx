import {
  Component,
  lazy,
  Suspense,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from "react";
import {
  ArrowLeft,
  ArrowRight,
  Award,
  BookOpen,
  BookOpenText,
  Bookmark,
  Calculator,
  CalendarDays,
  ChevronLeft,
  Compass as CompassIcon,
  Download,
  Flower2,
  Grid2X2,
  GraduationCap,
  HandHeart,
  Headphones,
  House,
  LibraryBig,
  Moon,
  ScrollText,
  Search,
  Settings,
  Sparkles,
  Star,
  Sun,
  WifiOff,
} from "lucide-react";
import {
  db,
  descriptions,
  editions,
  go,
  paths,
  put,
  sync,
  toast,
  useFile,
  useStore,
  type Surah,
  type Verse,
} from "./data";
import {
  AudioService,
  AYAH_RECITERS,
  CALC_METHODS,
  CacheService,
  DatabaseService,
  OFFLINE_AUDIO_CACHE,
} from "./services";
import { Alerts, Compass, Prayer } from "./Prayer";
import { Reader, Index, Save, Share, Status } from "./Reader";
import { AuthGate } from "./components/AuthGate";
import { OnboardingModal } from "./components/OnboardingModal";
import { AdhanOverlay, type AdhanEventDetail } from "./components/AdhanOverlay";
import { UpdateModal } from "./components/UpdateModal";
import { APK_DOWNLOAD_URL, APP_VERSION } from "./config/version";
import {
  checkForUpdates,
  type UpdateInfo,
} from "./services/UpdateService";
import { App as CapApp } from "@capacitor/app";

const PersistentAudioBar = lazy(() =>
  import("./components/AudioPlayer").then((m) => ({
    default: m.PersistentAudioBar,
  })),
);

const Adhkar = lazy(() =>
  import("./Content").then((m) => ({ default: m.Adhkar })),
);
const GlobalSearch = lazy(() =>
  import("./Content").then((m) => ({ default: m.GlobalSearch })),
);
const Hadiths = lazy(() =>
  import("./Content").then((m) => ({ default: m.Hadiths })),
);
const Library = lazy(() =>
  import("./Content").then((m) => ({ default: m.Library })),
);
const Names = lazy(() =>
  import("./Content").then((m) => ({ default: m.Names })),
);
const Saved = lazy(() =>
  import("./Content").then((m) => ({ default: m.Saved })),
);
const Tasbih = lazy(() =>
  import("./Content").then((m) => ({ default: m.Tasbih })),
);
const AudioLibrary = lazy(() =>
  import("./components/AudioPlayer").then((m) => ({ default: m.AudioLibrary })),
);
const HajjUmrahGuide = lazy(() =>
  import("./components/AdvancedTools").then((m) => ({
    default: m.HajjUmrahGuide,
  })),
);
const HifzTracker = lazy(() =>
  import("./components/AdvancedTools").then((m) => ({
    default: m.HifzTracker,
  })),
);
const HijriCalendar = lazy(() =>
  import("./components/AdvancedTools").then((m) => ({
    default: m.HijriCalendar,
  })),
);
const IslamicAssistant = lazy(() =>
  import("./components/AdvancedTools").then((m) => ({
    default: m.IslamicAssistant,
  })),
);
const KhatmaTracker = lazy(() =>
  import("./components/AdvancedTools").then((m) => ({
    default: m.KhatmaTracker,
  })),
);
const TajweedAcademy = lazy(() =>
  import("./components/AdvancedTools").then((m) => ({
    default: m.TajweedAcademy,
  })),
);
const ZakatCalculator = lazy(() =>
  import("./components/AdvancedTools").then((m) => ({
    default: m.ZakatCalculator,
  })),
);

const primaryNav = [
  ["home", "الرئيسية", House],
  ["quran", "القرآن", BookOpen],
  ["adhkar", "الأذكار", HandHeart],
  ["hadith", "الحديث", ScrollText],
] as const;

const sidebarExtra = [
  ["audio", "التلاوات الصوتية", Headphones],
  ["prayer", "مواقيت الصلاة", CalendarDays],
  ["qibla", "اتجاه القبلة", CompassIcon],
  ["khatma", "متابعة الختمة", Award],
  ["hifz", "الحفظ والمراجعة", BookOpenText],
  ["tajweed", "أكاديمية التجويد", GraduationCap],
  ["calendar", "التقويم الهجري", CalendarDays],
  ["zakat", "حاسبة الزكاة", Calculator],
  ["hajj", "الحج والعمرة", CompassIcon],
  ["assistant", "المساعد البحثي", Sparkles],
  ["library", "المكتبة", LibraryBig],
  ["saved", "المحفوظات", Bookmark],
  ["settings", "الإعدادات", Settings],
] as const;

function Header({
  route,
  offline,
}: {
  route: string;
  offline: boolean;
}) {
  const s = useStore(),
    dark = s.user_preferences?.dark;
  const activeRoute = route === "read" ? "quran" : route;

  return (
    <header>
      <div className="wrap bar">
        <button className="brand" onClick={() => go("home")}>
          <img src="/logo.svg" alt="" width={55} height={55} />
          <span>
            طاعة<small dir="ltr">MR1 TAA’A</small>
          </span>
        </button>

        <nav>
          {primaryNav.map(([k, label, Icon]) => (
            <button
              key={k}
              onClick={() => go(k)}
              className={activeRoute === k ? "selected" : ""}
            >
              <Icon />
              {label}
            </button>
          ))}
          <button
            onClick={() => go("all")}
            className={activeRoute === "all" ? "selected" : ""}
          >
            <Grid2X2 />
            المزيد
          </button>
        </nav>

        <div className="actions">
          {offline && (
            <span className="offlinePill" title="تعمل حالياً دون اتصال بالإنترنت">
              <WifiOff size={14} /> بدون إنترنت
            </span>
          )}
          <button
            className="icon"
            title="البحث الشامل"
            onClick={() => go("search")}
          >
            <Search />
          </button>
          <button
            className="icon"
            title="المحفوظات"
            onClick={() => go("saved")}
          >
            <Bookmark />
          </button>
          <button
            className="icon"
            title="تغيير المظهر"
            onClick={() =>
              put("user_preferences", { ...s.user_preferences, dark: !dark })
            }
          >
            {dark ? <Sun /> : <Moon />}
          </button>
        </div>
      </div>
    </header>
  );
}

function DesktopSidebar({ route }: { route: string }) {
  const activeRoute = route === "read" ? "quran" : route;
  return (
    <aside className="desktopSidebar" aria-label="التنقل الجانبي">
      <div className="sideGroup">
        {primaryNav.map(([k, label, Icon]) => (
          <button
            key={k}
            className={`sideBtn ${activeRoute === k ? "active" : ""}`}
            onClick={() => go(k)}
          >
            <Icon size={18} />
            <span>{label}</span>
          </button>
        ))}
      </div>
      <div className="sideDivider" />
      <div className="sideGroup">
        {sidebarExtra.map(([k, label, Icon]) => (
          <button
            key={k}
            className={`sideBtn ${activeRoute === k ? "active" : ""}`}
            onClick={() => go(k)}
          >
            <Icon size={17} />
            <span>{label}</span>
          </button>
        ))}
      </div>
    </aside>
  );
}

function MobileBottomNav({ route }: { route: string }) {
  const activeRoute = route === "read" ? "quran" : route;
  const items = [
    ["home", "الرئيسية", House],
    ["prayer", "الصلاة", CalendarDays],
    ["quran", "المصحف", BookOpen],
    ["adhkar", "الأذكار", HandHeart],
    ["all", "الأقسام", Grid2X2],
  ] as const;

  return (
    <nav className="mobileBottomNav floatingPillNav" aria-label="التنقل السفلي">
      {items.map(([k, label, Icon]) => (
        <button
          key={k}
          className={activeRoute === k ? "active" : ""}
          onClick={() => go(k)}
        >
          <Icon size={20} />
          <span>{label}</span>
        </button>
      ))}
    </nav>
  );
}

function Quick({ all = false }: { all?: boolean }) {
  const allSections = [
    ["audio", "التلاوات الصوتية والإذاعات", "تلاوات مرتلة وإذاعات القرآن الكريم المباشرة", Headphones],
    ["quran", "القرآن الكريم", "المصحف الشريف كاملاً بالقراءة المريحة", BookOpen],
    ["tafsir", "التفسير", "تفسير الآيات والموضوعات القرآنية", BookOpenText],
    ["hadith", "الحديث الشريف", "أحاديث الصحيحين مرتبة حسب الأبواب", ScrollText],
    ["adhkar", "الأذكار والأدعية", "أذكار الصباح والمساء وحصن المسلم", HandHeart],
    ["prayer", "مواقيت الصلاة", "المواقيت اليومية والتنبيهات ومتابعة الصلوات", CalendarDays],
    ["qibla", "اتجاه القبلة", "بوصلة القبلة نحو الكعبة المشرفة", CompassIcon],
    ["tasbih", "التسبيح", "مسبحة إلكترونية مع عداد يومي", Sparkles],
    ["khatma", "متابعة الختمة", "خطة ختم القرآن الكريم اليومية", Award],
    ["hifz", "الحفظ والمراجعة", "تنظيم ورد الحفظ وجلسات المراجعة", BookOpenText],
    ["tajweed", "أكاديمية التجويد", "دروس مبسّطة في أحكام التجويد", GraduationCap],
    ["library", "المكتبة الإسلامية", "أبواب وكتب مختارة للتعلم والتدبر", LibraryBig],
    ["names", "أسماء الله الحسنى", "الأسماء الحسنى ومعانيها المختصرة", Star],
    ["calendar", "التقويم الهجري", "التاريخ الهجري والمناسبات الإسلامية", CalendarDays],
    ["zakat", "حاسبة الزكاة", "حساب الزكاة بسهولة ودقة", Calculator],
    ["hajj", "دليل الحج والعمرة", "خطوات المناسك بالترتيب وقائمة المتابعة", CompassIcon],
    ["assistant", "المساعد البحثي", "بحث سريع في الآيات والأحاديث والأسماء الحسنى", Sparkles],
    ["saved", "المحفوظات والملاحظات", "الآيات والأحاديث والأذكار المحفوظة", Bookmark],
    ["search", "البحث الشامل", "ابحث في القرآن والحديث والأذكار والتفسير", Search],
    ["settings", "الإعدادات", "المظهر، المصحف، الصلاة، الصوتيات، والحساب", Settings],
  ] as const;

  if (all) {
    return (
      <section className="moreList" aria-label="جميع الأقسام">
        {allSections.map(([k, label, desc, Icon]) => (
          <button
            className="panel moreRow"
            key={k}
            onClick={() => go(k)}
          >
            <span className="moreIcon" aria-hidden="true">
              <Icon size={22} />
            </span>
            <span className="moreText">
              <strong>{label}</strong>
              <small>{desc}</small>
            </span>
            <ChevronLeft size={18} className="moreArrow" />
          </button>
        ))}
      </section>
    );
  }

  return (
    <section className="quick">
      <div className="between">
        <h2>الوصول السريع</h2>
        <button onClick={() => go("all")}>
          جميع الأقسام <ArrowLeft size={17} />
        </button>
      </div>
      <div className="shortcutsHome">
        {[0, 2, 4, 1].map((i) => (
          <button
            className="panel shortcut"
            key={i}
            onClick={() => go(paths[i])}
          >
            <img src={`/${i}.webp`} alt="" />
            {descriptions[i]}
          </button>
        ))}
      </div>
    </section>
  );
}

function ContinueCard({ verses }: { verses: Verse[] }) {
  const s = useStore();
  const lastNum = Number(s.reading_progress || 1);
  const last = verses[lastNum - 1] || verses[0];
  if (!last) return null;
  const dailyWird = Number(s.user_preferences?.dailyWird || 4);
  return (
    <button
      className="panel continueCard"
      style={{ marginTop: 18 }}
      onClick={() => go(`read/${last.num}`)}
    >
      <span className="continueIcon" aria-hidden="true">
        <BookOpen size={22} />
      </span>
      <span className="moreText">
        <strong>متابعة من حيث توقفت</strong>
        <small>
          سورة {last.name} • صفحة {last.page} • الجزء {last.juz} (وردك: {dailyWird} صفحات)
        </small>
      </span>
      <ChevronLeft size={20} className="moreArrow" />
    </button>
  );
}

const quotes = [
  [
    "لَا يُؤْمِنُ أَحَدُكُمْ حَتَّى يُحِبَّ لِأَخِيهِ مَا يُحِبُّ لِنَفْسِهِ",
    13,
  ],
  [
    "وَمَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الْآخِرِ فَلْيَقُلْ خَيْرًا أَوْ لِيَصْمُتْ",
    6018,
  ],
  ["وَأَنَّ أَحَبَّ الْأَعْمَالِ أَدْوَمُهَا إِلَى اللَّهِ وَإِنْ قَلَّ", 6464],
] as const;

function DailyProgressCard({ q }: { q?: Surah[] | null }) {
  const s = useStore();
  const isFriday = new Date().getDay() === 5;
  const tz = s.city?.[3] || "Asia/Riyadh";
  let todayStr = "";
  try {
    todayStr = new Date().toLocaleDateString("sv-SE", { timeZone: tz });
  } catch {
    todayStr = new Date().toLocaleDateString("sv-SE");
  }
  const prayersMap = s.daily_activity?.prayers || {};
  const todayPrayers: Record<string, boolean> = prayersMap[todayStr] || {};
  const prayersDone = [0, 2, 3, 4, 5].filter((i) => todayPrayers[i]).length;

  const adhkarMap = s.adhkar_progress || {};
  const adhkarDone =
    adhkarMap.day === todayStr
      ? Object.entries(adhkarMap).filter(
          ([k, val]) => k !== "day" && typeof val === "number" && val > 0,
        ).length
      : 0;

  const tasbihTotal =
    s.daily_activity?.day === todayStr
      ? Object.entries(s.daily_activity)
          .filter(([k, val]) => k !== "day" && k !== "prayers" && typeof val === "number")
          .reduce((acc, [, val]) => acc + Number(val || 0), 0)
      : 0;

  const tasbihGoal = Number(s.user_preferences?.tasbihGoal || 33);
  const progressParts = [
    prayersDone / 5,
    adhkarDone > 0 ? 1 : 0,
    Math.min(1, tasbihTotal / Math.max(1, tasbihGoal)),
    s.reading_progress && s.reading_progress > 1 ? 1 : 0,
  ];
  const pct = Math.round(
    (progressParts.reduce((a, b) => a + b, 0) / progressParts.length) * 100,
  );

  // Consecutive days streak based on logged prayers
  let streak = 0;
  for (let d = 0; d < 60; d++) {
    const dt = new Date(Date.now() - d * 86_400_000);
    let key = "";
    try {
      key = dt.toLocaleDateString("sv-SE", { timeZone: tz });
    } catch {
      key = dt.toLocaleDateString("sv-SE");
    }
    const dayObj = prayersMap[key] || {};
    const anyDone = [0, 2, 3, 4, 5].some((i) => dayObj[i]);
    if (anyDone) streak++;
    else if (d > 0) break;
  }

  const kahfFirstVerse = q?.[17]?.verses?.[0]?.num || 2141;

  return (
    <div className="stack" style={{ marginTop: 18 }}>
      {isFriday && (
        <div
          className="panel between"
          style={{
            flexWrap: "wrap",
            gap: 10,
            borderColor: "var(--gold)",
            background: "var(--soft)",
          }}
        >
          <div>
            <strong>جمعة مباركة — لا تنسَ سورة الكهف</strong>
            <br />
            <small className="muted">نورٌ ما بين الجمعتين والصلاة على النبي ﷺ</small>
          </div>
          <button className="primary" onClick={() => go(`read/${kahfFirstVerse}`)}>
            قراءة سورة الكهف
          </button>
        </div>
      )}

      <section className="panel stack">
        <div className="between" style={{ flexWrap: "wrap", gap: 8 }}>
          <h3 style={{ margin: 0 }}>إنجازي اليومي</h3>
          <span className="pill">
            {streak > 0 ? `🔥 مواظبة ${streak} يوم` : `${pct}% مكتمل`}
          </span>
        </div>
        <div
          style={{
            width: "100%",
            height: 10,
            background: "var(--line)",
            borderRadius: 999,
            overflow: "hidden",
          }}
          aria-label={`نسبة الإنجاز اليومي ${pct}%`}
        >
          <div
            style={{
              width: `${pct}%`,
              height: "100%",
              background: "var(--main)",
              transition: "width 0.3s ease",
            }}
          />
        </div>
        <div className="tools" style={{ flexWrap: "wrap" }}>
          <button className="chipBtn" onClick={() => go("prayer")}>
            الصلوات: {prayersDone}/5
          </button>
          <button className="chipBtn" onClick={() => go("adhkar/1")}>
            الأذكار المنجزة: {adhkarDone}
          </button>
          <button className="chipBtn" onClick={() => go("tasbih")}>
            التسبيح: {tasbihTotal}/{tasbihGoal}
          </button>
          <button
            className="chipBtn"
            onClick={() => go(`read/${s.reading_progress || 1}`)}
          >
            استكمال القراءة
          </button>
        </div>
      </section>
    </div>
  );
}

function Daily({ q }: { q: Surah[] }) {
  const s = useStore();
  const showDailyAdhkar = s.user_preferences?.showDailyAdhkar !== false;
  const d = Math.floor(Date.now() / 86400000),
    [surah, aya] = [
      [94, 5],
      [93, 5],
      [2, 152],
      [53, 39],
      [55, 60],
      [94, 6],
      [112, 1],
    ][d % 7],
    v = q?.[surah - 1]?.verses?.[aya - 1],
    [quote, num] = quotes[d % 3],
    z = [
      "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
      "سُبْحَانَ اللَّهِ الْعَظِيمِ",
      "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ",
    ][d % 3];
  if (!v) return null;
  return (
    <div className="daily">
      {[
        ["آية اليوم", v.text, `سورة ${v.name} • الآية ${aya}`, "read/" + v.num],
        [
          "حديث اليوم",
          "« " + quote + " »",
          "من صحيح البخاري • " + num,
          "hadith/0//" + num,
        ],
        [
          "ذكر اليوم",
          z,
          ["مسلم • 2692", "البخاري • 6406", "البخاري • 6384"][d % 3],
          "tasbih/" + (d % 3),
        ],
      ].filter((_x, i) => showDailyAdhkar || i !== 2).map(([title, text, label, path], i) => {
        const Icon = [BookOpenText, ScrollText, Flower2][i];
        return (
          <article className="panel" key={title}>
            <div className="between">
              <h3>
                <span>
                  <Icon size={21} />
                </span>
                {title}
              </h3>
              <div className="flex">
                <Save
                  id={i === 2 ? "tasbih/" + (d % 3) : path}
                  label={label}
                  text={text}
                />
                <Share text={text + " — " + label} />
              </div>
            </div>
            <button onClick={() => go(path)}>
              <p>{text}</p>
              <small>{label}</small>
            </button>
          </article>
        );
      })}
    </div>
  );
}

function SettingsPage({
  installPrompt,
  onClearInstall,
}: {
  installPrompt: any;
  onClearInstall: () => void;
}) {
  const s = useStore();
  const prefs = s.user_preferences || {};
  const notifRaw = s.notifications;
  const notifObj =
    typeof notifRaw === "boolean"
      ? {
          enabled: notifRaw,
          preMinutes: 10,
          sound: true,
          prayers: { 0: true, 2: true, 3: true, 4: true, 5: true },
        }
      : {
          enabled: !!notifRaw?.enabled,
          preMinutes:
            typeof notifRaw?.preMinutes === "number" ? notifRaw.preMinutes : 10,
          sound: notifRaw?.sound !== false,
          prayers: {
            0: notifRaw?.prayers?.[0] !== false,
            2: notifRaw?.prayers?.[2] !== false,
            3: notifRaw?.prayers?.[3] !== false,
            4: notifRaw?.prayers?.[4] !== false,
            5: notifRaw?.prayers?.[5] !== false,
          } as Record<number, boolean>,
        };

  const [tab, setTab] = useState<
    "appearance" | "quran" | "prayer" | "audio" | "worship" | "account"
  >("appearance");
  const [email, set] = useState(""),
    [password, setPassword] = useState(""),
    [authMode, setAuthMode] = useState<"login" | "signup" | "magic">("login"),
    [user, account] = useState(""),
    [lastSync, setLastSync] = useState(""),
    [cachedAudioCount, setCachedAudioCount] = useState(0),
    [busy, wait] = useState(false);

  const setPref = (partial: Record<string, any>) =>
    put("user_preferences", { ...prefs, ...partial });

  const setNotif = (partial: Record<string, any>) =>
    put("notifications", { ...notifObj, ...partial });

  useEffect(() => {
    AudioService.listCachedUrls()
      .then((setUrls) => setCachedAudioCount(setUrls.size))
      .catch(() => {});
  }, []);

  useEffect(() => {
    if (!db) return;
    db.auth
      .getSession()
      .then(({ data }) => account(data.session?.user.email || ""));
    const { data: sub } = db.auth.onAuthStateChange((_ev, session) => {
      account(session?.user.email || "");
    });
    return () => sub.subscription.unsubscribe();
  }, []);

  async function offline() {
    wait(true);
    try {
      await CacheService.downloadOfflineTextBundle();
      toast("تم تنزيل القرآن والصحيحين والأذكار للعمل دون إنترنت");
    } catch {
      toast("تعذر التنزيل، تحقق من الاتصال وأعد المحاولة");
    } finally {
      wait(false);
    }
  }

  async function clearOfflineAudio() {
    try {
      if (typeof caches !== "undefined") {
        await caches.delete(OFFLINE_AUDIO_CACHE);
      }
      setCachedAudioCount(0);
      toast("تم مسح جميع التلاوات المحفوظة");
    } catch {
      toast("تعذر مسح التلاوات المحفوظة");
    }
  }

  async function transfer(down: boolean) {
    if (
      !confirm(
        down
          ? "استبدال البيانات المحلية بالنسخة السحابية؟"
          : "تحديث النسخة السحابية ببيانات هذا الجهاز؟",
      )
    )
      return;
    wait(true);
    try {
      await sync(down);
      setLastSync(new Date().toLocaleTimeString("ar-EG"));
      toast(
        down ? "تمت الاستعادة من السحابة بنجاح" : "تم رفع النسخة السحابية بنجاح",
      );
    } catch (err: any) {
      toast(`فشلت المزامنة: ${err?.message || "يرجى إعادة المحاولة"}`);
    } finally {
      wait(false);
    }
  }

  async function handleAuth(e: React.FormEvent) {
    e.preventDefault();
    if (!db) return;
    wait(true);
    try {
      if (authMode === "magic") {
        const { error } = await db.auth.signInWithOtp({
          email,
          options: { emailRedirectTo: `${window.location.origin}/#settings` },
        });
        toast(
          error
            ? `تعذر إرسال الرابط: ${error.message}`
            : "راجع بريدك لتسجيل الدخول",
        );
        return;
      }
      if (authMode === "signup") {
        const { data, error } = await db.auth.signUp({ email, password });
        if (error) {
          toast(`تعذر إنشاء الحساب: ${error.message}`);
          return;
        }
        if (data.session?.user) {
          await DatabaseService.switchOwner(data.session.user.id, true);
          account(data.session.user.email || "");
          toast("تم إنشاء الحساب ونقل بياناتك المحلية");
        } else {
          toast("تم إنشاء الحساب، راجع بريدك للتأكيد");
        }
        setPassword("");
        return;
      }
      const { data, error } = await db.auth.signInWithPassword({
        email,
        password,
      });
      if (error) {
        toast(`بيانات الدخول غير صحيحة: ${error.message}`);
        return;
      }
      if (data.session?.user) {
        await DatabaseService.switchOwner(data.session.user.id, true);
        account(data.session.user.email || "");
        toast("تم تسجيل الدخول بنجاح — يمكنك الآن الرفع أو الاستعادة");
      }
      setPassword("");
    } finally {
      wait(false);
    }
  }

  function importBackup(file: File | undefined) {
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      try {
        const count = DatabaseService.importJson(String(reader.result || ""));
        toast(`تم استيراد ${count} أقسام من النسخة الاحتياطية`);
      } catch (err: any) {
        toast(`تعذر الاستيراد: ${err?.message || "ملف غير صالح"}`);
      }
    };
    reader.readAsText(file);
  }

  async function installApp() {
    if (!installPrompt) return;
    installPrompt.prompt();
    await installPrompt.userChoice.catch(() => {});
    onClearInstall();
  }

  function resetPreferences() {
    if (!confirm("هل تريد إعادة ضبط جميع التفضيلات إلى الوضع الافتراضي؟"))
      return;
    put("user_preferences", {});
    toast("تمت إعادة ضبط التفضيلات");
  }

  const tabs = [
    ["appearance", "المظهر والعرض"],
    ["quran", "المصحف والقراءة"],
    ["prayer", "الصلاة والتنبيهات"],
    ["audio", "الصوتيات والتلاوة"],
    ["worship", "الأذكار والختمة"],
    ["account", "الحساب والبيانات"],
  ] as const;

  const themes = [
    ["emerald", "زمردي", "#04735b"],
    ["royal", "أزرق ملكي", "#1d4e89"],
    ["amber", "عنبر ذهبي", "#9a5b13"],
    ["plum", "بنفسجي هادئ", "#6a3d7a"],
  ] as const;

  return (
    <div className="stack">
      <div className="settingsTabs">
        {tabs.map(([id, label]) => (
          <button
            key={id}
            className={tab === id ? "primary" : ""}
            onClick={() => setTab(id)}
          >
            {label}
          </button>
        ))}
      </div>

      {tab === "appearance" && (
        <section className="panel stack">
          <h2>المظهر والعرض</h2>

          <div className="settingsRow">
            <div>
              <strong>الوضع الليلي</strong>
              <br />
              <small className="muted">مريح للعين أثناء القراءة المسائية</small>
            </div>
            <button
              className={prefs.dark ? "primary" : ""}
              onClick={() => setPref({ dark: !prefs.dark })}
            >
              {prefs.dark ? <Sun size={16} /> : <Moon size={16} />}
              {prefs.dark ? "التبديل للفاتح" : "تفعيل الداكن"}
            </button>
          </div>

          <div className="settingsRow">
            <div>
              <strong>لون السمة</strong>
              <br />
              <small className="muted">اختر الطابع اللوني المناسب لك</small>
            </div>
            <div className="tools" style={{ flexWrap: "wrap" }}>
              {themes.map(([key, label, color]) => (
                <button
                  key={key}
                  className={`swatch ${(prefs.theme || "emerald") === key ? "active" : ""}`}
                  onClick={() => setPref({ theme: key })}
                >
                  <i style={{ background: color }} />
                  {label}
                </button>
              ))}
            </div>
          </div>

          <div className="settingsRow">
            <div>
              <strong>حجم خط الواجهة</strong>
              <br />
              <small className="muted">ينطبق على القوائم والبطاقات والنصوص</small>
            </div>
            <div className="tools">
              {[
                ["sm", "صغير"],
                ["md", "عادي"],
                ["lg", "كبير"],
              ].map(([key, label]) => (
                <button
                  key={key}
                  className={(prefs.uiSize || "md") === key ? "primary" : ""}
                  onClick={() => setPref({ uiSize: key })}
                >
                  {label}
                </button>
              ))}
            </div>
          </div>

          <div className="settingsRow">
            <div>
              <strong>تقليل الحركة</strong>
              <br />
              <small className="muted">إيقاف التأثيرات الانتقالية لسرعة واستقرار أعلى</small>
            </div>
            <button
              className={prefs.reduceMotion ? "primary" : ""}
              onClick={() => setPref({ reduceMotion: !prefs.reduceMotion })}
            >
              {prefs.reduceMotion ? "مفعّل" : "إيقاف"}
            </button>
          </div>

          <div className="settingsRow">
            <div>
              <strong>الترتيب الأولي للتطبيق</strong>
              <br />
              <small className="muted">استعادة المظهر والخطوط للوضع الأصلي</small>
            </div>
            <button onClick={resetPreferences}>إعادة ضبط المظهر</button>
          </div>
        </section>
      )}

      {tab === "quran" && (
        <section className="panel stack">
          <h2>المصحف والقراءة</h2>

          <div className="settingsRow">
            <div>
              <strong>خلفية ورق المصحف</strong>
              <br />
              <small className="muted">اختر لون الصفحة الأريح لقراءتك</small>
            </div>
            <div className="tools">
              {[
                ["ivory", "عاجي"],
                ["sepia", "ورق قديم"],
                ["night", "ليلي"],
              ].map(([k, label]) => (
                <button
                  key={k}
                  className={(prefs.paper || "ivory") === k ? "primary" : ""}
                  onClick={() => setPref({ paper: k })}
                >
                  {label}
                </button>
              ))}
            </div>
          </div>

          <div className="settingsRow">
            <div>
              <strong>نوع خط المصحف</strong>
              <br />
              <small className="muted">خط مصحف المدينة أو أميري أو نسخ</small>
            </div>
            <div className="tools" style={{ flexWrap: "wrap" }}>
              <button
                className={(prefs.quranFont || "madinah") === "madinah" ? "primary" : ""}
                onClick={() => setPref({ quranFont: "madinah" })}
              >
                مصحف المدينة
              </button>
              <button
                className={prefs.quranFont === "amiri" ? "primary" : ""}
                onClick={() => setPref({ quranFont: "amiri" })}
              >
                خط أميري
              </button>
              <button
                className={prefs.quranFont === "naskh" ? "primary" : ""}
                onClick={() => setPref({ quranFont: "naskh" })}
              >
                خط نسخ
              </button>
            </div>
          </div>

          <div
            className="settingsRow"
            style={{ flexDirection: "column", alignItems: "stretch" }}
          >
            <div className="between">
              <strong>حجم خط الآيات ({prefs.size || 29}px)</strong>
              <small className="muted">معاينة مباشرة</small>
            </div>
            <input
              type="range"
              min={20}
              max={48}
              step={1}
              value={prefs.size || 29}
              onChange={(e) => setPref({ size: Number(e.target.value) })}
            />
            <p
              className="mushaf"
              style={{
                fontSize: prefs.size || 29,
                textAlign: "center",
                margin: "6px 0",
                fontFamily:
                  prefs.quranFont === "naskh"
                    ? "'Noto Naskh Arabic', 'KFGQPC Hafs', Amiri, serif"
                    : prefs.quranFont === "amiri"
                      ? "Amiri, 'KFGQPC Hafs', serif"
                      : "'KFGQPC Hafs', Amiri, 'Noto Naskh Arabic', serif",
              }}
            >
              بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ
            </p>
          </div>

          <div className="settingsRow">
            <div>
              <strong>التفسير الافتراضي</strong>
              <br />
              <small className="muted">يُفتح تلقائياً عند عرض التفسير داخل المصحف</small>
            </div>
            <select
              value={prefs.defaultTafsir || "ar.muyassar"}
              onChange={(e) => setPref({ defaultTafsir: e.target.value })}
            >
              {Object.entries(editions).map(([k, label]) => (
                <option key={k} value={k}>
                  {label}
                </option>
              ))}
            </select>
          </div>
        </section>
      )}

      {tab === "prayer" && (
        <section className="panel stack">
          <h2>الصلاة والتنبيهات</h2>

          <div className="settingsRow">
            <div>
              <strong>طريقة حساب المواقيت</strong>
              <br />
              <small className="muted">اختر الهيئة المعتمدة في بلدك</small>
            </div>
            <select
              value={prefs.method || "UmmAlQura"}
              onChange={(e) => setPref({ method: e.target.value })}
            >
              {Object.entries(CALC_METHODS).map(([k, v]) => (
                <option key={k} value={k}>
                  {v.label}
                </option>
              ))}
            </select>
          </div>

          <div className="settingsRow">
            <div>
              <strong>حساب وقت العصر</strong>
              <br />
              <small className="muted">المذهب الفقهي المعتمد لديك</small>
            </div>
            <select
              value={prefs.madhab || "Shafi"}
              onChange={(e) => setPref({ madhab: e.target.value })}
            >
              <option value="Shafi">الجمهور (شافعي / مالكي / حنبلي)</option>
              <option value="Hanafi">المذهب الحنفي</option>
            </select>
          </div>

          <div className="settingsRow">
            <div>
              <strong>تعديل التاريخ الهجري</strong>
              <br />
              <small className="muted">ضبط يدوي لمطابقة رؤية الهلال في بلدك</small>
            </div>
            <select
              value={Number(prefs.hijriOffset || 0)}
              onChange={(e) => setPref({ hijriOffset: Number(e.target.value) })}
            >
              <option value={-2}>-2 يوم</option>
              <option value={-1}>-1 يوم</option>
              <option value={0}>تلقائي (0)</option>
              <option value={1}>+1 يوم</option>
              <option value={2}>+2 يوم</option>
            </select>
          </div>

          <div className="settingsRow">
            <div>
              <strong>التذكير قبل الأذان</strong>
              <br />
              <small className="muted">إرسال تنبيه تمهيدي قبل دخول الوقت</small>
            </div>
            <select
              value={notifObj.preMinutes}
              onChange={(e) =>
                setNotif({ preMinutes: Number(e.target.value) })
              }
            >
              <option value={0}>بدون تذكير</option>
              <option value={5}>5 دقائق</option>
              <option value={10}>10 دقائق</option>
              <option value={15}>15 دقيقة</option>
              <option value={20}>20 دقيقة</option>
            </select>
          </div>

          <div className="settingsRow">
            <div>
              <strong>نغمة التنبيه</strong>
              <br />
              <small className="muted">تشغيل نغمة لطيفة عند حلول وقت الصلاة</small>
            </div>
            <button
              className={notifObj.sound ? "primary" : ""}
              onClick={() => setNotif({ sound: !notifObj.sound })}
            >
              {notifObj.sound ? "مفعّلة" : "صامتة"}
            </button>
          </div>

          <div className="settingsRow">
            <div>
              <strong>الصلوات المفعّل تنبيهها</strong>
              <br />
              <small className="muted">تخصيص كل صلاة على حدة</small>
            </div>
            <div className="tools" style={{ flexWrap: "wrap" }}>
              {[
                [0, "الفجر"],
                [2, "الظهر"],
                [3, "العصر"],
                [4, "المغرب"],
                [5, "العشاء"],
              ].map(([idx, label]) => {
                const i = Number(idx);
                const on = notifObj.prayers[i];
                return (
                  <button
                    key={i}
                    className={on ? "primary" : ""}
                    onClick={() =>
                      setNotif({
                        prayers: { ...notifObj.prayers, [i]: !on },
                      })
                    }
                  >
                    {label}
                  </button>
                );
              })}
            </div>
          </div>

          <button className="primary" onClick={() => go("prayer")}>
            فتح صفحة المواقيت وتغيير المدينة
          </button>
        </section>
      )}

      {tab === "audio" && (
        <section className="panel stack">
          <h2>الصوتيات والتلاوة</h2>

          <div className="settingsRow">
            <div>
              <strong>القارئ الافتراضي</strong>
              <br />
              <small className="muted">يُستخدم في قراءة الآيات داخل المصحف</small>
            </div>
            <select
              value={prefs.voice || AYAH_RECITERS[0].id}
              onChange={(e) => setPref({ voice: e.target.value })}
            >
              {AYAH_RECITERS.map((r) => (
                <option key={r.id} value={r.id}>
                  {r.name}
                </option>
              ))}
            </select>
          </div>

          <div className="settingsRow">
            <div>
              <strong>سرعة التشغيل الافتراضية</strong>
              <br />
              <small className="muted">تطبَّق على المشغّل الصوتي</small>
            </div>
            <div className="tools">
              {[0.75, 1, 1.25, 1.5].map((rate) => (
                <button
                  key={rate}
                  className={(prefs.audioRate || 1) === rate ? "primary" : ""}
                  onClick={() => {
                    setPref({ audioRate: rate });
                    AudioService.setRate(rate);
                  }}
                >
                  {rate}x
                </button>
              ))}
            </div>
          </div>

          <div className="settingsRow">
            <div>
              <strong>التلاوات المحفوظة دون إنترنت</strong>
              <br />
              <small className="muted">
                عدد السور المحفوظة حالياً: {cachedAudioCount}
              </small>
            </div>
            <div className="tools">
              <button onClick={() => go("audio")}>إدارة التلاوات</button>
              {cachedAudioCount > 0 && (
                <button className="dangerBtn" onClick={clearOfflineAudio}>
                  مسح المحفوظات الصوتية
                </button>
              )}
            </div>
          </div>
        </section>
      )}

      {tab === "worship" && (
        <section className="panel stack">
          <h2>الأذكار والختمة والتسبيح</h2>

          <div className="settingsRow">
            <div>
              <strong>الهدف اليومي للختمة (صفحات)</strong>
              <br />
              <small className="muted">مثال: 20 صفحة يومياً لختم المصحف في شهر</small>
            </div>
            <select
              value={prefs.dailyGoalPages || 20}
              onChange={(e) =>
                setPref({ dailyGoalPages: Number(e.target.value) })
              }
            >
              {[4, 10, 20, 30, 40, 60].map((p) => (
                <option key={p} value={p}>
                  {p} صفحة / يوم
                </option>
              ))}
            </select>
          </div>

          <div className="settingsRow">
            <div>
              <strong>هدف التسبيح الافتراضي</strong>
              <br />
              <small className="muted">العدد المقترح لكل جولة تسبيح</small>
            </div>
            <div className="tools">
              {[33, 99, 100, 1000].map((n) => (
                <button
                  key={n}
                  className={(prefs.tasbihGoal || 33) === n ? "primary" : ""}
                  onClick={() => setPref({ tasbihGoal: n })}
                >
                  {n}
                </button>
              ))}
            </div>
          </div>

          <div className="settingsRow">
            <div>
              <strong>الاهتزاز عند التسبيح</strong>
              <br />
              <small className="muted">إحساس خفيف بالضغط على الهواتف الداعمة</small>
            </div>
            <button
              className={prefs.vibrate !== false ? "primary" : ""}
              onClick={() => setPref({ vibrate: prefs.vibrate === false })}
            >
              {prefs.vibrate !== false ? "مفعّل" : "إيقاف"}
            </button>
          </div>

          <div className="settingsRow">
            <div>
              <strong>بطاقة الأذكار اليومية</strong>
              <br />
              <small className="muted">عرض بطاقة الذكر اليومي في الصفحة الرئيسية</small>
            </div>
            <button
              className={prefs.showDailyAdhkar !== false ? "primary" : ""}
              onClick={() =>
                setPref({ showDailyAdhkar: prefs.showDailyAdhkar === false })
              }
            >
              {prefs.showDailyAdhkar !== false ? "ظاهرة" : "مخفية"}
            </button>
          </div>
        </section>
      )}

      {tab === "account" && (
        <div className="stack">
          <section className="panel stack">
            <h2>الاستخدام دون إنترنت والنسخ الاحتياطي</h2>
            <p className="muted">
              تُحفظ علاماتك ومفضلاتك وتقدمك وملاحظاتك تلقائياً على هذا الجهاز.
              يمكنك تنزيل المحتوى النصي للعمل الكامل بدون اتصال بالإنترنت.
            </p>
            <div className="tools" style={{ flexWrap: "wrap" }}>
              <button disabled={busy} className="primary" onClick={offline}>
                <Download size={17} />
                {busy ? "جارٍ التنزيل…" : "تنزيل النصوص للعمل دون إنترنت"}
              </button>
              {installPrompt && (
                <button onClick={installApp}>
                  <Download size={17} /> تثبيت التطبيق على الجهاز
                </button>
              )}
              <button
                onClick={() => {
                  const blob = new Blob([DatabaseService.exportJson()], {
                    type: "application/json",
                  });
                  const a = document.createElement("a");
                  a.href = URL.createObjectURL(blob);
                  a.download = `taaa-backup-${new Date().toLocaleDateString("sv-SE")}.json`;
                  a.click();
                  URL.revokeObjectURL(a.href);
                  toast("تم تصدير النسخة الاحتياطية");
                }}
              >
                تصدير نسخة احتياطية
              </button>
              <label style={{ cursor: "pointer" }}>
                <input
                  type="file"
                  accept="application/json,.json"
                  style={{ display: "none" }}
                  onChange={(e) => {
                    importBackup(e.target.files?.[0]);
                    e.target.value = "";
                  }}
                />
                <span
                  className="pill"
                  style={{
                    display: "inline-flex",
                    alignItems: "center",
                    gap: 6,
                    padding: "9px 14px",
                  }}
                >
                  استيراد نسخة احتياطية
                </span>
              </label>
            </div>
          </section>

          <section className="panel stack">
            <h2>الحساب والمزامنة السحابية</h2>
            {!db ? (
              <p className="muted">
                أنت تستخدم الموقع حالياً بوضع الحفظ المحلي على هذا الجهاز.
              </p>
            ) : user ? (
              <>
                <p>
                  مسجّل الدخول: <strong>{user}</strong>
                  {lastSync ? ` • آخر مزامنة: ${lastSync}` : ""}
                </p>
                <div className="tools" style={{ flexWrap: "wrap" }}>
                  <button
                    disabled={busy}
                    className="primary"
                    onClick={() => transfer(false)}
                  >
                    حفظ بياناتي في السحابة
                  </button>
                  <button disabled={busy} onClick={() => transfer(true)}>
                    استعادة بياناتي من السحابة
                  </button>
                  <button
                    disabled={busy}
                    onClick={async () => {
                      await db?.auth.signOut();
                      await DatabaseService.switchOwner("guest", false);
                      localStorage.removeItem("taaa_guest_mode");
                      account("");
                      toast("تم تسجيل الخروج بنجاح");
                      window.dispatchEvent(new Event("open-auth"));
                    }}
                  >
                    تسجيل الخروج
                  </button>
                </div>
              </>
            ) : (
              <div className="stack">
                <div className="tools" style={{ flexWrap: "wrap" }}>
                  <button
                    type="button"
                    className={authMode === "login" ? "primary" : ""}
                    onClick={() => setAuthMode("login")}
                  >
                    تسجيل الدخول
                  </button>
                  <button
                    type="button"
                    className={authMode === "signup" ? "primary" : ""}
                    onClick={() => setAuthMode("signup")}
                  >
                    إنشاء حساب جديد
                  </button>
                  <button
                    type="button"
                    className={authMode === "magic" ? "primary" : ""}
                    onClick={() => setAuthMode("magic")}
                  >
                    رابط دخول بالبريد
                  </button>
                </div>
                <form
                  className="tools"
                  style={{ flexWrap: "wrap" }}
                  onSubmit={handleAuth}
                >
                  <input
                    type="email"
                    required
                    autoComplete="email"
                    placeholder="البريد الإلكتروني"
                    value={email}
                    onChange={(e) => set(e.target.value)}
                  />
                  {authMode !== "magic" && (
                    <input
                      type="password"
                      required
                      minLength={6}
                      autoComplete={
                        authMode === "signup"
                          ? "new-password"
                          : "current-password"
                      }
                      placeholder="كلمة المرور (6 أحرف على الأقل)"
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                    />
                  )}
                  <button disabled={busy} className="primary">
                    {busy
                      ? "جارٍ المعالجة…"
                      : authMode === "login"
                        ? "دخول"
                        : authMode === "signup"
                          ? "إنشاء حساب"
                          : "إرسال رابط الدخول"}
                  </button>
                </form>
                <small className="muted">
                  تتم مزامنة العلامات والمفضلة والختمة والحفظ والملاحظات وقوائم
                  التشغيل وتفضيلاتك بين جميع أجهزتك بأمان.
                </small>
              </div>
            )}
          </section>

          <section className="panel stack">
            <h2>تحديثات التطبيق</h2>
            <p className="muted">
              الإصدار الحالي: <strong>{APP_VERSION}</strong>. يتحقق التطبيق
              تلقائياً عند الفتح من وجود نسخة أحدث ويظهر لك رابط التحميل
              المباشر.
            </p>
            <div className="tools" style={{ flexWrap: "wrap" }}>
              <button
                type="button"
                className="primary"
                onClick={async () => {
                  toast("جارٍ التحقق من وجود تحديث…");
                  const res = await checkForUpdates(true);
                  if (res.status === "available" && res.update) {
                    window.dispatchEvent(
                      new CustomEvent("open-update", { detail: res.update }),
                    );
                  } else if (res.status === "latest") {
                    toast("أنت تستخدم أحدث إصدار من التطبيق");
                  } else {
                    toast("تعذر التحقق الآن، تأكد من الاتصال بالإنترنت");
                  }
                }}
              >
                التحقق من وجود تحديث
              </button>
              <a
                href={APK_DOWNLOAD_URL}
                target="_blank"
                rel="noopener noreferrer"
                className="btnLink"
              >
                <Download size={16} />
                تحميل أحدث نسخة (APK)
              </a>
              <button
                type="button"
                onClick={() => {
                  navigator.clipboard
                    ?.writeText(APK_DOWNLOAD_URL)
                    .then(() => toast("تم نسخ رابط تحميل التطبيق المباشر"))
                    .catch(() => toast(APK_DOWNLOAD_URL));
                }}
              >
                نسخ رابط التحميل
              </button>
            </div>
          </section>

          <section className="panel stack">
            <h2>إدارة البيانات المحلية</h2>
            <p className="muted">
              يمكنك إعادة ضبط التفضيلات أو مسح البيانات المحفوظة على هذا الجهاز.
            </p>
            <div className="tools" style={{ flexWrap: "wrap" }}>
              <button onClick={resetPreferences}>إعادة ضبط الإعدادات</button>
              <button
                className="dangerBtn"
                onClick={() => {
                  if (
                    !confirm(
                      "سيتم مسح العلامات والمفضلة والملاحظات والتقدم المحلي على هذا الجهاز. هل أنت متأكد؟",
                    )
                  )
                    return;
                  DatabaseService.merge({
                    bookmarks: {},
                    favorite_verses: {},
                    favorite_hadiths: {},
                    favorite_surahs: {},
                    personal_notes: {},
                    adhkar_progress: {},
                    khatma_progress: null,
                    hifz_progress: null,
                    playlists: [],
                    daily_activity: {},
                    reading_progress: 1,
                  });
                  toast("تم مسح البيانات المحلية");
                }}
              >
                مسح البيانات المحلية
              </button>
            </div>
          </section>
        </div>
      )}
    </div>
  );
}

export class ErrorBoundary extends Component<
  { children: ReactNode },
  { hasError: boolean; message: string }
> {
  state = { hasError: false, message: "" };

  static getDerivedStateFromError(error: Error) {
    return { hasError: true, message: error?.message || "" };
  }

  componentDidCatch(error: Error) {
    console.error("MR1 TAA'A UI error:", error);
  }

  render() {
    if (this.state.hasError) {
      return (
        <div
          dir="rtl"
          style={{
            minHeight: "100vh",
            display: "grid",
            placeItems: "center",
            padding: 24,
            background: "#f7f9f6",
            color: "#152f2a",
            fontFamily: "Tajawal, Arial, sans-serif",
            textAlign: "center",
          }}
        >
          <div
            style={{
              maxWidth: 460,
              background: "#fff",
              border: "1px solid #e3eae5",
              borderRadius: 20,
              padding: 28,
            }}
          >
            <img
              src="/logo.svg"
              alt="طاعة"
              width={56}
              height={56}
              style={{ margin: "0 auto 12px", display: "block" }}
            />
            <h1 style={{ fontSize: 22, margin: "0 0 8px" }}>
              حدث خطأ غير متوقع أثناء عرض الصفحة
            </h1>
            <p style={{ color: "#657773", margin: "0 0 18px", fontSize: 14 }}>
              يمكنك إعادة تحميل الصفحة أو مسح ذاكرة التخزين المؤقت والمحاولة مجدداً.
            </p>
            {this.state.message && (
              <pre
                dir="ltr"
                style={{
                  textAlign: "left",
                  fontSize: 12,
                  background: "#f4f6f5",
                  padding: 10,
                  borderRadius: 10,
                  overflowX: "auto",
                  marginBottom: 16,
                  color: "#7f1d1d",
                }}
              >
                {this.state.message}
              </pre>
            )}
            <button
              type="button"
              onClick={() => {
                this.setState({ hasError: false, message: "" });
                location.hash = "#home";
                location.reload();
              }}
              style={{
                background: "#08745b",
                color: "#fff",
                border: 0,
                borderRadius: 12,
                padding: "10px 20px",
                fontWeight: 700,
                cursor: "pointer",
              }}
            >
              إعادة تحميل الصفحة
            </button>
          </div>
        </div>
      );
    }
    return this.props.children;
  }
}

const current = () => location.hash.replace(/^#\/?/, "") || "home";

export default function App() {
  const [hash, route] = useState(current),
    [notice, msg] = useState(""),
    [offline, setOffline] = useState(
      typeof navigator !== "undefined" ? !navigator.onLine : false,
    ),
    [installPrompt, setInstallPrompt] = useState<any>(null),
    [authChecked, setAuthChecked] = useState(() => !db),
    [showAuth, setShowAuth] = useState(false),
    [adhanDetail, setAdhanDetail] = useState<AdhanEventDetail | null>(null),
    [updateInfo, setUpdateInfo] = useState<UpdateInfo | null>(null),
    [showOnboarding, setShowOnboarding] = useState(
      () =>
        typeof localStorage !== "undefined" &&
        localStorage.getItem("taaa_onboarded") !== "1",
    ),
    s = useStore(),
    [page, a, b, c] = hash.split("/"),
    { data: q, error } = useFile<Surah[]>("/quran.json"),
    verses = useMemo<Verse[]>(() => q?.flatMap((x) => x.verses) || [], [q]);

  useEffect(() => {
    const onAdhan = (e: Event) => {
      const d = (e as CustomEvent<AdhanEventDetail>).detail;
      if (d?.prayerName) setAdhanDetail(d);
    };
    const onUpdate = (e: Event) => {
      const d = (e as CustomEvent<UpdateInfo>).detail;
      if (d?.version) setUpdateInfo(d);
    };
    window.addEventListener("adhan-trigger", onAdhan);
    window.addEventListener("open-update", onUpdate);
    return () => {
      window.removeEventListener("adhan-trigger", onAdhan);
      window.removeEventListener("open-update", onUpdate);
    };
  }, []);

  // Silent in-app update check on launch (works inside Android APK & web)
  useEffect(() => {
    if (!authChecked || showAuth) return;
    let alive = true;
    const t = window.setTimeout(() => {
      checkForUpdates(false).then((res) => {
        if (alive && res.status === "available" && res.update) {
          setUpdateInfo(res.update);
        }
      });
    }, 1800);
    return () => {
      alive = false;
      window.clearTimeout(t);
    };
  }, [authChecked, showAuth]);

  useEffect(() => {
    const reopen = () => setShowAuth(true);
    window.addEventListener("open-auth", reopen);
    if (!db) return () => window.removeEventListener("open-auth", reopen);
    let live = true;
    db.auth
      .getSession()
      .then(({ data }) => {
        if (!live) return;
        const hasSession = !!data.session?.user;
        // Mandatory login gate whenever Supabase auth is configured
        setShowAuth(!hasSession);
        setAuthChecked(true);
      })
      .catch(() => {
        if (!live) return;
        setShowAuth(false);
        setAuthChecked(true);
      });
    return () => {
      live = false;
      window.removeEventListener("open-auth", reopen);
    };
  }, []);

  useEffect(() => {
    if ("serviceWorker" in navigator)
      navigator.serviceWorker.register("/sw.js").catch(() => {});
    let timer: number;
    const listen = (e: any) => {
      msg(e.detail);
      clearTimeout(timer);
      timer = window.setTimeout(() => msg(""), 3400);
    };
    const change = () => route(current());
    const onOff = () => setOffline(true);
    const onOn = () => setOffline(false);
    const onInstall = (e: Event) => {
      e.preventDefault();
      setInstallPrompt(e);
    };
    const onKey = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        go("search");
      }
    };

    window.addEventListener("hashchange", change);
    window.addEventListener("notice", listen);
    window.addEventListener("offline", onOff);
    window.addEventListener("online", onOn);
    window.addEventListener("beforeinstallprompt", onInstall);
    window.addEventListener("keydown", onKey);
    return () => {
      window.removeEventListener("hashchange", change);
      window.removeEventListener("notice", listen);
      window.removeEventListener("offline", onOff);
      window.removeEventListener("online", onOn);
      window.removeEventListener("beforeinstallprompt", onInstall);
      window.removeEventListener("keydown", onKey);
    };
  }, []);

  useEffect(() => {
    const key = "taaa_scroll_" + hash;
    const saved = Number(sessionStorage.getItem(key) || 0);
    if (page !== "read") {
      if (saved > 0) requestAnimationFrame(() => window.scrollTo?.(0, saved));
      else window.scrollTo?.(0, 0);
    }
    const saveScroll = () => {
      sessionStorage.setItem(key, String(window.scrollY || 0));
    };
    window.addEventListener("scroll", saveScroll, { passive: true });
    return () => window.removeEventListener("scroll", saveScroll);
  }, [hash, page]);

  // Native Android hardware back button handling (Capacitor)
  useEffect(() => {
    let sub: { remove: () => Promise<void> } | null = null;
    try {
      CapApp.addListener("backButton", () => {
        const dismissEvt = new Event("dismiss-overlay", { cancelable: true });
        const notDismissed = window.dispatchEvent(dismissEvt);
        if (!notDismissed) return;
        const cur = current();
        if (cur !== "home") {
          if (history.state?.inside) history.back();
          else go("home");
        } else {
          CapApp.exitApp?.();
        }
      })
        .then((handle) => {
          sub = handle;
        })
        .catch(() => {});
    } catch {
      // Browser environment without native bridge
    }
    return () => {
      sub?.remove?.().catch(() => {});
    };
  }, []);

  const title =
    descriptions[paths.indexOf(page)] ||
    (
      {
        all: "جميع الأقسام",
        saved: "المحفوظات والملاحظات",
        settings: "الإعدادات",
        search: "البحث الشامل",
        read: "المصحف الشريف",
      } as Record<string, string>
    )[page];

  function content() {
    switch (page) {
      case "home":
        return (
          <>
            <Prayer home />
            {q && <ContinueCard verses={verses} />}
            <DailyProgressCard q={q} />
            <Quick />
            {q ? <Daily q={q} /> : <Status error={error} />}
          </>
        );
      case "all":
        return <Quick all />;
      case "prayer":
        return <Prayer />;
      case "qibla":
        return <Compass />;
      case "calendar":
        return <HijriCalendar />;
      case "tajweed":
        return <TajweedAcademy />;
      case "zakat":
        return <ZakatCalculator />;
      case "hajj":
        return <HajjUmrahGuide />;
      case "settings":
        return (
          <SettingsPage
            installPrompt={installPrompt}
            onClearInstall={() => setInstallPrompt(null)}
          />
        );
      case "saved":
        return <Saved />;
      case "hadith":
        return (
          <Hadiths
            key={hash}
            b={Number(a) >= 0 && Number(a) <= 5 ? Number(a) : 0}
            section={b}
            num={c}
          />
        );
      case "library":
        return <Library />;
      case "tasbih":
        return <Tasbih initial={a} />;
      case "names":
        return <Names index={a} />;
    }
    if (!q) return <Status error={error} />;
    switch (page) {
      case "quran":
      case "tafsir":
        return <Index q={q} verses={verses} tafsir={page === "tafsir"} />;
      case "read":
        return <Reader q={q} verses={verses} n={+a} explain={b} />;
      case "audio":
        return <AudioLibrary q={q} />;
      case "khatma":
        return <KhatmaTracker verses={verses} />;
      case "hifz":
        return <HifzTracker q={q} />;
      case "assistant":
        return <IslamicAssistant verses={verses} />;
      case "adhkar":
        return <Adhkar verses={verses} group={+a || 1} />;
      case "search":
        return <GlobalSearch verses={verses} />;
      default:
        return <Quick all />;
    }
  }

  const prefs = s.user_preferences || {};
  const appClasses = [
    "app",
    prefs.dark ? "dark" : "",
    prefs.theme && prefs.theme !== "emerald" ? `theme-${prefs.theme}` : "",
    prefs.uiSize && prefs.uiSize !== "md" ? `ui-${prefs.uiSize}` : "",
    prefs.reduceMotion ? "reduce-motion" : "",
  ]
    .filter(Boolean)
    .join(" ");

  const isReader = page === "read";

  return (
    <div className={appClasses}>
      {!authChecked ? (
        <div className="authGate" dir="rtl">
          <div className="panel authCard centered">جارٍ التحميل…</div>
        </div>
      ) : showAuth ? (
        <AuthGate
          onAuthenticated={() => {
            setShowAuth(false);
            go("home");
          }}
        />
      ) : (
        <>
          <Alerts />
          {!isReader && <Header route={page} offline={offline} />}
          {isReader ? (
            <Suspense fallback={<Status />}>{content()}</Suspense>
          ) : (
            <div className="appShell wrap">
              <DesktopSidebar route={page} />
              <main className="mainCol">
                {page !== "home" && (
                  <div className="heading">
                    <button
                      className="icon"
                      title="رجوع"
                      onClick={() => {
                        if (history.state?.inside) history.back();
                        else go("home");
                      }}
                    >
                      <ArrowRight />
                    </button>
                    <h1>{title || "أقسام طاعة"}</h1>
                  </div>
                )}
                <Suspense fallback={<Status />}>{content()}</Suspense>
                <footer className="between">
                  <span>
                    <Star size={15} /> نورٌ في يومك، ورفيقٌ في رحلتك.
                  </span>
                  <button onClick={() => go("settings")}>
                    <Settings size={17} />
                    الإعدادات
                  </button>
                </footer>
              </main>
            </div>
          )}

          {!isReader && (
            <>
              <Suspense fallback={null}>
                <PersistentAudioBar />
              </Suspense>
              <MobileBottomNav route={page} />
            </>
          )}

          {adhanDetail && (
            <AdhanOverlay
              detail={adhanDetail}
              onClose={() => setAdhanDetail(null)}
            />
          )}

          {updateInfo && (
            <UpdateModal
              info={updateInfo}
              onClose={() => setUpdateInfo(null)}
            />
          )}

          {notice && (
            <div className="toast" role="status">
              {notice}
            </div>
          )}
          {showOnboarding && (
            <OnboardingModal onDone={() => setShowOnboarding(false)} />
          )}
        </>
      )}
    </div>
  );
}
