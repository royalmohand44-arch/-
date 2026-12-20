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
  ChevronDown,
  Compass as CompassIcon,
  Download,
  Flower2,
  Grid2X2,
  GraduationCap,
  HandHeart,
  Headphones,
  House,
  LibraryBig,
  Menu,
  Moon,
  ScrollText,
  Search,
  Settings,
  Sparkles,
  Star,
  Sun,
  WifiOff,
  X,
} from "lucide-react";
import {
  db,
  descriptions,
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
import { CacheService, DatabaseService } from "./services";
import { Alerts, Compass, Prayer } from "./Prayer";
import { Reader, Index, Save, Share, Status } from "./Reader";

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
  ["audio", "التلاوات", Headphones],
  ["adhkar", "الأذكار", HandHeart],
  ["hadith", "الحديث", ScrollText],
] as const;

const sidebarExtra = [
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
  onToggleMenu,
  menuOpen,
}: {
  route: string;
  offline: boolean;
  onToggleMenu: () => void;
  menuOpen: boolean;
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
          <button onClick={onToggleMenu} aria-expanded={menuOpen}>
            <Grid2X2 />
            المزيد
            <ChevronDown size={15} />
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
          <button
            className="icon mobile"
            title="القائمة"
            onClick={onToggleMenu}
          >
            <Menu />
          </button>
        </div>

        {menuOpen && (
          <>
            <button
              className="scrim"
              aria-label="إغلاق القائمة"
              onClick={onToggleMenu}
            />
            <div className="dropdown panel" onClick={onToggleMenu}>
              <div className="between">
                <h3>أقسام طاعة</h3>
                <button title="إغلاق" onClick={onToggleMenu}>
                  <X />
                </button>
              </div>
              {["home", ...paths, "saved", "search", "settings"].map((k, i) => (
                <button className="row" key={k} onClick={() => go(k)}>
                  {
                    [
                      "الرئيسية",
                      ...descriptions,
                      "المحفوظات والملاحظات",
                      "البحث الشامل",
                      "الإعدادات والمصادر",
                    ][i]
                  }
                  <ArrowLeft size={15} />
                </button>
              ))}
            </div>
          </>
        )}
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

function MobileBottomNav({
  route,
  onMore,
}: {
  route: string;
  onMore: () => void;
}) {
  const activeRoute = route === "read" ? "quran" : route;
  const items = [
    ["home", "الرئيسية", House],
    ["quran", "المصحف", BookOpen],
    ["audio", "التلاوات", Headphones],
    ["adhkar", "الأذكار", HandHeart],
  ] as const;

  return (
    <nav className="mobileBottomNav" aria-label="التنقل السفلي">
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
      <button onClick={onMore}>
        <Grid2X2 size={20} />
        <span>المزيد</span>
      </button>
    </nav>
  );
}

function Quick({ all = false }: { all?: boolean }) {
  const advancedShortcuts = [
    ["audio", "التلاوات الصوتية", Headphones],
    ["khatma", "متابعة الختمة", Award],
    ["hifz", "الحفظ والمراجعة", BookOpenText],
    ["tajweed", "أكاديمية التجويد", GraduationCap],
    ["calendar", "التقويم الهجري", CalendarDays],
    ["zakat", "حاسبة الزكاة", Calculator],
    ["hajj", "دليل الحج والعمرة", CompassIcon],
    ["assistant", "المساعد البحثي", Sparkles],
    ["saved", "المحفوظات والملاحظات", Bookmark],
    ["search", "البحث الشامل", Search],
    ["settings", "الإعدادات والمصادر", Settings],
  ] as const;

  return (
    <section className="quick">
      {!all && (
        <div className="between">
          <h2>الوصول السريع</h2>
          <button onClick={() => go("all")}>
            جميع الأقسام <ArrowLeft size={17} />
          </button>
        </div>
      )}
      <div className="shortcuts">
        {(all ? [0, 1, 2, 3, 4, 5, 6, 7, 8] : [0, 1, 2, 3, 4, 5, 6, 8]).map(
          (i) => (
            <button
              className="panel shortcut"
              key={i}
              onClick={() => go(paths[i])}
            >
              <img src={`/${i}.webp`} alt="" />
              {i === 5 ? "المكتبة" : descriptions[i]}
            </button>
          ),
        )}
        {all &&
          advancedShortcuts.map(([k, label, Icon]) => (
            <button
              className="panel shortcut"
              key={k}
              onClick={() => go(k)}
            >
              <Icon size={28} color="var(--main)" />
              {label}
            </button>
          ))}
      </div>
      {!all && (
        <div className="featureRibbon">
          {(
            [
              ["audio", "التلاوات", Headphones],
              ["khatma", "الختمة", Award],
              ["hifz", "الحفظ", BookOpenText],
              ["tajweed", "التجويد", GraduationCap],
              ["calendar", "التقويم الهجري", CalendarDays],
              ["zakat", "الزكاة", Calculator],
              ["hajj", "الحج والعمرة", CompassIcon],
              ["assistant", "المساعد البحثي", Sparkles],
            ] as const
          ).map(([k, lbl, Icon]) => (
            <button
              key={k}
              className="ribbonChip"
              onClick={() => go(k)}
            >
              <Icon size={16} />
              <span>{lbl}</span>
            </button>
          ))}
        </div>
      )}
    </section>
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

function Daily({ q }: { q: Surah[] }) {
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
      ].map(([title, text, label, path], i) => {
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

function SettingsPage({ installPrompt, onClearInstall }: { installPrompt: any; onClearInstall: () => void }) {
  const [email, set] = useState(""),
    [password, setPassword] = useState(""),
    [authMode, setAuthMode] = useState<"login" | "signup" | "magic">("login"),
    [user, account] = useState(""),
    [lastSync, setLastSync] = useState(""),
    [busy, wait] = useState(false);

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
      toast("تم حفظ القرآن والصحيحين والأذكار للاستخدام دون اتصال");
    } catch {
      toast("تعذر التنزيل. تحقق من الاتصال وأعد فتح التطبيق");
    } finally {
      wait(false);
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
      toast(down ? "تمت الاستعادة من السحابة بنجاح" : "تم رفع النسخة السحابية بنجاح");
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
        toast(error ? `تعذر إرسال الرابط: ${error.message}` : "راجع بريدك لتسجيل الدخول");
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
          toast("تم إنشاء الحساب ونقل بيانات الضيف المحلية");
        } else {
          toast("تم إنشاء الحساب، راجع بريدك للتأكيد");
        }
        setPassword("");
        return;
      }
      const { data, error } = await db.auth.signInWithPassword({ email, password });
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
        toast(`تم استيراد ${count} قسم من النسخة الاحتياطية`);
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

  return (
    <div className="stack">
      <section className="panel stack">
        <h2>الاستخدام دون إنترنت (PWA)</h2>
        <p>
          تُحفظ التفضيلات والتقدم والختمة والملاحظات محلياً على هذا الجهاز عبر
          IndexedDB. يمكنك تنزيل القرآن الكريم والصحيحين والأذكار (نحو 18
          ميغابايت) للعمل الكامل دون اتصال. التلاوات الصوتية والتفاسير المباشرة
          تحتاج إلى اتصال بالإنترنت.
        </p>
        <div className="tools">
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
            تصدير نسخة احتياطية JSON
          </button>
          <label className="fileBtn" style={{ cursor: "pointer" }}>
            <input
              type="file"
              accept="application/json,.json"
              style={{ display: "none" }}
              onChange={(e) => {
                importBackup(e.target.files?.[0]);
                e.target.value = "";
              }}
            />
            <span className="pill" style={{ display: "inline-flex", alignItems: "center", gap: 6, padding: "9px 14px" }}>
              استيراد نسخة احتياطية JSON
            </span>
          </label>
        </div>
      </section>

      <section className="panel stack">
        <h2>الحساب والمزامنة السحابية (Supabase)</h2>
        {!db ? (
          <p>
            التطبيق يعمل الآن بكامل ميزاته في <strong>وضع الضيف المحلي</strong>.
            لتفعيل المزامنة السحابية، أنشئ مشروع Supabase ونفّذ ملف{" "}
            <code>supabase.sql</code> ثم عيّن <code>VITE_SUPABASE_URL</code> و
            <code>VITE_SUPABASE_ANON_KEY</code> (راجع <code>.env.example</code>).
          </p>
        ) : user ? (
          <>
            <p>
              مسجّل الدخول: <strong>{user}</strong>
              {lastSync ? ` • آخر مزامنة: ${lastSync}` : ""}
            </p>
            <div className="tools">
              <button disabled={busy} className="primary" onClick={() => transfer(false)}>
                رفع نسخة سحابية
              </button>
              <button disabled={busy} onClick={() => transfer(true)}>
                استعادة من السحابة
              </button>
              <button
                disabled={busy}
                onClick={async () => {
                  await db?.auth.signOut();
                  await DatabaseService.switchOwner("guest", false);
                  account("");
                  toast("تم تسجيل الخروج والعودة لوضع الضيف");
                }}
              >
                تسجيل الخروج
              </button>
            </div>
          </>
        ) : (
          <div className="stack">
            <div className="tools">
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
            <form className="tools" onSubmit={handleAuth}>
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
                  autoComplete={authMode === "signup" ? "new-password" : "current-password"}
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
              تتم مزامنة العلامات، المفضلة، الختمة، الحفظ، الملاحظات، قوائم التشغيل، وتفضيلاتك بأمان عبر RLS.
            </small>
          </div>
        )}
      </section>

      <section className="panel stack">
        <h2>المصادر الموثوقة والتراخيص</h2>
        <a href="https://github.com/risan/quran-json" target="_blank" rel="noreferrer">
          النص العثماني: Risan Bagja Pradana • Quran JSON 3.1.2 (CC BY-SA 4.0)
        </a>
        <a href="https://alquran.cloud/api" target="_blank" rel="noreferrer">
          AlQuran Cloud • فهرسة الصفحات والأجزاء والحزب والتفاسير والتلاوات
        </a>
        <a href="https://quranenc.com/en/home/api/" target="_blank" rel="noreferrer">
          QuranEnc API • المختصر في التفسير والترجمات المعتمدة
        </a>
        <a href="https://api-docs.quran.foundation/" target="_blank" rel="noreferrer">
          Quran Foundation / Quran.com API v4 • معاني الكلمات
        </a>
        <a href="https://docs.mp3quran.net/" target="_blank" rel="noreferrer">
          MP3Quran API v3/v4 • مكتبة القراء والروايات الكاملة
        </a>
        <a href="https://aladhan.com/prayer-times-api" target="_blank" rel="noreferrer">
          AlAdhan API • التحقق المباشر من مواقيت الصلاة
        </a>
        <a href="https://github.com/fawazahmed0/hadith-api" target="_blank" rel="noreferrer">
          كتب الحديث: fawazahmed0 Hadith API • Unlicense
        </a>
        <a href="https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB" target="_blank" rel="noreferrer">
          أذكار الصباح والمساء • Seen Arabic
        </a>
        <a href="https://github.com/asellam/HisnElMuslim" target="_blank" rel="noreferrer">
          حصن المسلم (133 باباً) • Abdellah Sellam • MIT
        </a>
        <a href="/Seen.txt">ترخيص MIT للأذكار</a>
        <a href="/Hisn.txt">ترخيص MIT لحصن المسلم</a>
        <a href="https://github.com/batoulapps/adhan-js" target="_blank" rel="noreferrer">
          الحساب الفلكي المحلي لمواقيت الصلاة والقبلة: Adhan JS • MIT
        </a>
      </section>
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
    [menuOpen, setMenuOpen] = useState(false),
    [offline, setOffline] = useState(
      typeof navigator !== "undefined" ? !navigator.onLine : false,
    ),
    [installPrompt, setInstallPrompt] = useState<any>(null),
    s = useStore(),
    [page, a, b, c] = hash.split("/"),
    { data: q, error } = useFile<Surah[]>("/quran.json"),
    verses = useMemo<Verse[]>(() => q?.flatMap((x) => x.verses) || [], [q]);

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

    window.addEventListener("hashchange", change);
    window.addEventListener("notice", listen);
    window.addEventListener("offline", onOff);
    window.addEventListener("online", onOn);
    window.addEventListener("beforeinstallprompt", onInstall);
    return () => {
      window.removeEventListener("hashchange", change);
      window.removeEventListener("notice", listen);
      window.removeEventListener("offline", onOff);
      window.removeEventListener("online", onOn);
      window.removeEventListener("beforeinstallprompt", onInstall);
    };
  }, []);

  useEffect(() => {
    if (page !== "read") window.scrollTo?.(0, 0);
  }, [hash, page]);

  const title =
    descriptions[paths.indexOf(page)] ||
    (
      {
        all: "جميع الأقسام",
        saved: "المحفوظات والملاحظات",
        settings: "الإعدادات والمصادر",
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

  return (
    <div className={"app " + (s.user_preferences?.dark ? "dark" : "")}>
      <Alerts />
      <Header
        route={page}
        offline={offline}
        menuOpen={menuOpen}
        onToggleMenu={() => setMenuOpen(!menuOpen)}
      />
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
              الإعدادات والمصادر
            </button>
          </footer>
        </main>
      </div>

      <Suspense fallback={null}>
        <PersistentAudioBar />
      </Suspense>
      <MobileBottomNav route={page} onMore={() => setMenuOpen(true)} />

      {notice && (
        <div className="toast" role="status">
          {notice}
        </div>
      )}
    </div>
  );
}
