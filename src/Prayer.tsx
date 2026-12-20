import { useEffect, useMemo, useState } from "react";
import {
  Bell,
  BellRing,
  CalendarDays,
  Check,
  ChevronDown,
  Clock3,
  LocateFixed,
  MapPin,
  Moon,
  MoonStar,
  Navigation,
  RefreshCw,
  Sun,
  Sunrise,
  Sunset,
  SunMedium,
  CloudSun,
  Volume2,
  X,
} from "lucide-react";
import { go, put, toast, useStore } from "./data";
import {
  CALC_METHODS,
  CalendarService,
  CITIES,
  PrayerService,
  QiblaService,
  type AsrMadhabKey,
  type CalcMethodKey,
  type CityTuple,
} from "./services";

const labels = ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"];
const icons = [MoonStar, Sunrise, Sun, CloudSun, Sunset, Moon];
const pad = (x: number) => String(x).padStart(2, "0");

function isValidCity(c: any): c is CityTuple {
  if (
    !Array.isArray(c) ||
    c.length < 4 ||
    typeof c[0] !== "string" ||
    typeof c[1] !== "number" ||
    typeof c[2] !== "number" ||
    !Number.isFinite(c[1]) ||
    !Number.isFinite(c[2]) ||
    typeof c[3] !== "string"
  ) {
    return false;
  }
  try {
    new Intl.DateTimeFormat("en", { timeZone: c[3] });
    return true;
  } catch {
    return false;
  }
}

export function usePlace(): CityTuple {
  const s = useStore();
  return isValidCity(s.city) ? s.city : (CITIES[0] as CityTuple);
}

export function Place() {
  const city = usePlace(),
    [open, show] = useState(false),
    [q, search] = useState(""),
    [busy, wait] = useState(false);

  function pick(c: CityTuple) {
    put("city", c);
    show(false);
    search("");
  }

  function locate() {
    if (!navigator.geolocation) return toast("تحديد الموقع غير مدعوم في هذا المتصفح");
    wait(true);
    navigator.geolocation.getCurrentPosition(
      ({ coords: c }) => {
        wait(false);
        pick([
          "موقعي الحالي",
          c.latitude,
          c.longitude,
          Intl.DateTimeFormat().resolvedOptions().timeZone,
        ]);
        toast("تم تحديد موقعك بنجاح");
      },
      (err) => {
        wait(false);
        const msg =
          err.code === 1
            ? "تم رفض إذن الموقع. اختر المدينة يدوياً أو اسمح بالموقع من الإعدادات."
            : "تعذر الحصول على الموقع حالياً. اختر المدينة يدوياً.";
        toast(msg);
      },
      { timeout: 12000 },
    );
  }

  const filtered = CITIES.filter((c) => c[0].includes(q.trim()));

  return (
    <>
      <button className="place" onClick={() => show(true)}>
        <MapPin size={19} />
        {city[0]}
        <ChevronDown size={16} />
      </button>
      {open && (
        <div
          className="overlay"
          onClick={() => show(false)}
          onKeyDown={(e) => e.key === "Escape" && show(false)}
        >
          <section
            role="dialog"
            aria-label="الموقع"
            className="panel modal"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="between">
              <h2>تحديد المدينة</h2>
              <button aria-label="إغلاق" onClick={() => show(false)}>
                <X />
              </button>
            </div>
            <button className="primary" disabled={busy} onClick={locate}>
              <LocateFixed />
              {busy ? "جارٍ تحديد الموقع…" : "استخدام موقعي الحالي (GPS)"}
            </button>
            <input
              autoFocus
              value={q}
              placeholder="ابحث عن مدينة…"
              onChange={(e) => search(e.target.value)}
            />
            {filtered.map((c) => (
              <button className="row" key={c[0]} onClick={() => pick(c)}>
                <span>{c[0]}</span>
                <small dir="ltr">
                  {c[1].toFixed(2)}, {c[2].toFixed(2)}
                </small>
              </button>
            ))}
            {!filtered.length && (
              <p>المدينة غير مدرجة، استخدم موقعك الحالي (GPS).</p>
            )}
          </section>
        </div>
      )}
    </>
  );
}

export function useTimes(offset = 0) {
  const s = useStore(),
    city = usePlace(),
    [now, tick] = useState(Date.now),
    zone = city[3],
    rawMethod = s.user_preferences?.method,
    method = (
      rawMethod && rawMethod in CALC_METHODS ? rawMethod : "UmmAlQura"
    ) as CalcMethodKey,
    madhab = (
      s.user_preferences?.madhab === "Hanafi" ? "Hanafi" : "Shafi"
    ) as AsrMadhabKey;

  useEffect(() => {
    const id = setInterval(() => tick(Date.now()), 1000);
    return () => clearInterval(id);
  }, []);

  let dateStr: string;
  try {
    dateStr = new Date(now).toLocaleDateString("sv-SE", { timeZone: zone });
  } catch {
    dateStr = new Date(now).toISOString().slice(0, 10);
  }
  if (!/^\d{4}-\d{2}-\d{2}$/.test(dateStr)) {
    dateStr = new Date(now).toISOString().slice(0, 10);
  }
  const { times, tomorrowFajr, day, source } = useMemo(() => {
    const d = new Date(dateStr + "T12:00:00");
    const safeDay = isNaN(+d) ? new Date() : d;
    safeDay.setDate(safeDay.getDate() + offset);
    const res = PrayerService.calculateLocal(city, safeDay, method, madhab);
    return { ...res, day: safeDay };
  }, [city, dateStr, method, madhab, offset]);

  const i = times.findIndex((d, j) => j !== 1 && +d > now),
    next = i < 0 ? 0 : i,
    target = i < 0 ? tomorrowFajr : times[i],
    left = Math.max(0, Math.ceil((+target - now) / 1000)),
    count = [Math.floor(left / 3600), Math.floor(left / 60) % 60, left % 60]
      .map(pad)
      .join(":");

  const fmt = (d: Date) =>
    isNaN(+d)
      ? "—"
      : d.toLocaleTimeString("ar-EG-u-nu-latn", {
          timeZone: zone,
          hour12: true,
          hour: "2-digit",
          minute: "2-digit",
        });

  return {
    times,
    day,
    next,
    target,
    count,
    fmt,
    method,
    madhab,
    source,
    valid: times.every((d) => !isNaN(+d)),
    date: dateStr,
    city,
  };
}

const PRAYER_INDICES = [0, 2, 3, 4, 5] as const;

interface NotifConfig {
  enabled: boolean;
  preMinutes: number;
  sound: boolean;
  prayers: Record<number, boolean>;
}

function readNotifConfig(raw: any): NotifConfig {
  if (typeof raw === "boolean") {
    return {
      enabled: raw,
      preMinutes: 10,
      sound: true,
      prayers: { 0: true, 2: true, 3: true, 4: true, 5: true },
    };
  }
  const obj = raw && typeof raw === "object" ? raw : {};
  return {
    enabled: !!obj.enabled,
    preMinutes: typeof obj.preMinutes === "number" ? obj.preMinutes : 10,
    sound: obj.sound !== false,
    prayers: {
      0: obj.prayers?.[0] !== false,
      2: obj.prayers?.[2] !== false,
      3: obj.prayers?.[3] !== false,
      4: obj.prayers?.[4] !== false,
      5: obj.prayers?.[5] !== false,
    },
  };
}

import { AdhanVoicesPanel } from "./components/AdhanVoicesPanel";
import { playAdhanVoice } from "./services/AdhanAudioService";

function playAdhanChime() {
  void playAdhanVoice().then((ok) => {
    if (ok) return;
    try {
      const AC = window.AudioContext || (window as any).webkitAudioContext;
      if (!AC) return;
      const ctx = new AC();
      const notes = [523.25, 659.25, 783.99, 659.25];
      notes.forEach((freq, i) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = "sine";
        osc.frequency.value = freq;
        const start = ctx.currentTime + i * 0.35;
        gain.gain.setValueAtTime(0.001, start);
        gain.gain.exponentialRampToValueAtTime(0.18, start + 0.05);
        gain.gain.exponentialRampToValueAtTime(0.001, start + 0.9);
        osc.connect(gain);
        gain.connect(ctx.destination);
        osc.start(start);
        osc.stop(start + 0.95);
      });
      window.setTimeout(() => ctx.close().catch(() => {}), 3000);
    } catch {
      // ignore audio restriction errors
    }
  });
}

export function Alerts() {
  const { times } = useTimes(),
    s = useStore(),
    cfg = readNotifConfig(s.notifications);
  useEffect(() => {
    if (
      !cfg.enabled ||
      !("Notification" in window) ||
      Notification.permission !== "granted"
    )
      return;
    const notifyUser = (title: string, chime: boolean, prayerIdx?: number) => {
      toast(title);
      if (chime && cfg.sound) playAdhanChime();
      if (prayerIdx !== undefined) {
        window.dispatchEvent(
          new CustomEvent("adhan-trigger", {
            detail: {
              prayerName: labels[prayerIdx],
              prayerIndex: prayerIdx,
              timeLabel: times[prayerIdx]?.toLocaleTimeString("ar-EG-u-nu-latn", {
                hour: "2-digit",
                minute: "2-digit",
                hour12: true,
              }) || "",
            },
          }),
        );
      }
      if (navigator.serviceWorker?.controller)
        navigator.serviceWorker.ready
          .then((r) => r.showNotification(title))
          .catch(() => {});
      else {
        try {
          new Notification(title);
        } catch {
          // ignore
        }
      }
    };
    const timers: ReturnType<typeof setTimeout>[] = [];
    times.forEach((d, i) => {
      if (i === 1 || !cfg.prayers[i]) return;
      const delay = +d - Date.now();
      if (delay > 0) {
        timers.push(
          setTimeout(
            () => notifyUser("حان وقت صلاة " + labels[i], true, i),
            delay,
          ),
        );
      }
      if (cfg.preMinutes > 0) {
        const preDelay = delay - cfg.preMinutes * 60_000;
        if (preDelay > 0) {
          timers.push(
            setTimeout(
              () =>
                notifyUser(
                  `متبقي ${cfg.preMinutes} دقائق على أذان ${labels[i]}`,
                  false,
                ),
              preDelay,
            ),
          );
        }
      }
    });
    return () => timers.forEach(clearTimeout);
  }, [times, s.notifications]);
  return null;
}

function dates(day: Date, hijriOffset = 0) {
  const hijriDate = hijriOffset
    ? new Date(day.getTime() + hijriOffset * 86_400_000)
    : day;
  const { hijri } = CalendarService.formatDualDate(hijriDate);
  const { gregorian } = CalendarService.formatDualDate(day);
  return (
    <div className="date">
      <CalendarDays size={17} />
      {hijri}
      <i />
      {gregorian}
    </div>
  );
}

export function Prayer({ home = false }: { home?: boolean }) {
  const s = useStore(),
    [offset, setOffset] = useState(0),
    [prayerTab, setPrayerTab] = useState<"adhan" | "log" | "calc">("adhan"),
    { day, times, next, target, fmt, count, valid, method, madhab, city, date } =
      useTimes(offset),
    [cal, setCal] = useState(""),
    [apiData, setApiData] = useState<{
      times: string[];
      hijriLabel: string;
      source: string;
    } | null>(null),
    [apiBusy, setApiBusy] = useState(false);

  const notifCfg = readNotifConfig(s.notifications);
  const dailyLog: Record<string, boolean> =
    s.daily_activity?.prayers?.[date] || {};
  const recentPrayerIdx = useMemo(() => {
    if (offset !== 0 || !valid) return -1;
    const now = Date.now();
    for (const i of PRAYER_INDICES) {
      const diff = now - +times[i];
      if (diff >= 0 && diff <= 20 * 60_000) return i;
    }
    return -1;
  }, [offset, valid, times, count]);

  function updateNotif(partial: Partial<NotifConfig>) {
    put("notifications", { ...notifCfg, ...partial });
  }

  function togglePrayerDone(idx: number) {
    const prevAll = s.daily_activity || {};
    const prevPrayers = prevAll.prayers || {};
    const nextDay = { ...dailyLog, [idx]: !dailyLog[idx] };
    put("daily_activity", {
      ...prevAll,
      prayers: { ...prevPrayers, [date]: nextDay },
    });
  }

  async function bell() {
    if (notifCfg.enabled) {
      updateNotif({ enabled: false });
      toast("تم إيقاف تنبيهات الصلاة");
      return;
    }
    if (
      !("Notification" in window) ||
      (await Notification.requestPermission().catch(() => null)) !== "granted"
    )
      return toast("التنبيهات غير مدعومة أو لم يُمنح الإذن");
    updateNotif({ enabled: true });
    toast("تم تفعيل التنبيهات أثناء فتح التطبيق");
  }

  async function checkAlAdhan() {
    setApiBusy(true);
    const res = await PrayerService.fetchAlAdhanTimings(
      city,
      day,
      method,
      madhab,
    );
    setApiBusy(false);
    if (!res) {
      toast("تعذر التحقق المباشر حالياً — يستمر الحساب المحلي.");
      return;
    }
    setApiData(res);
    toast("تم تحديث المقارنة المباشرة للمواقيت");
  }

  return (
    <>
      {home && (
        <div className="welcome between">
          <div>
            <h1>
              السلام عليكم ورحمة الله <SunMedium className="sun" />
            </h1>
            {dates(day, Number(s.user_preferences?.hijriOffset || 0))}
          </div>
          <Place />
        </div>
      )}
      <section className="hero">
        <div className="pattern" />
        <div className="heroTop">
          <div>
            {!offset && valid ? (
              <>
                <div className="upcoming">
                  الصلاة القادمة{" "}
                  <button
                    aria-label="تنبيهات الصلاة"
                    title="تنبيهات الصلاة أثناء فتح التطبيق"
                    onClick={bell}
                  >
                    {notifCfg.enabled ? <BellRing /> : <Bell />}
                  </button>
                </div>
                <div className="next">
                  <strong>{labels[next]}</strong>
                  <span>{fmt(target)}</span>
                </div>
                <div className="remaining">
                  <Clock3 size={18} /> متبقي على الأذان <b dir="ltr">{count}</b>
                </div>
              </>
            ) : (
              <h2>
                {valid
                  ? "مواقيت اليوم المحدد"
                  : "تعذر حساب جميع الأوقات لهذا الموقع"}
              </h2>
            )}
          </div>
        </div>
        <div className="times">
          {times.map((d, i) => {
            const Icon = icons[i];
            return (
              <button
                key={i}
                onClick={() =>
                  home
                    ? go("prayer")
                    : document
                        .querySelector("#options")
                        ?.scrollIntoView?.({ behavior: "smooth" })
                }
                className={i === next && !offset && valid ? "current" : ""}
              >
                <Icon />
                <span>
                  {labels[i]}
                  <b>{fmt(i === next && !offset ? target : d)}</b>
                </span>
              </button>
            );
          })}
        </div>
      </section>
      {!home && (
        <section className="panel stack" id="options">
          <div className="between" style={{ flexWrap: "wrap", gap: 8 }}>
            <Place />
            {dates(day, Number(s.user_preferences?.hijriOffset || 0))}
          </div>

          <div className="hScrollTabs" role="tablist" aria-label="أقسام الصلاة">
            <button
              type="button"
              role="tab"
              aria-selected={prayerTab === "adhan"}
              className={prayerTab === "adhan" ? "primary" : ""}
              onClick={() => setPrayerTab("adhan")}
            >
              الأذان والتنبيهات
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={prayerTab === "log"}
              className={prayerTab === "log" ? "primary" : ""}
              onClick={() => setPrayerTab("log")}
            >
              سجل اليوم ({PRAYER_INDICES.filter((i) => dailyLog[i]).length}/5)
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={prayerTab === "calc"}
              className={prayerTab === "calc" ? "primary" : ""}
              onClick={() => setPrayerTab("calc")}
            >
              الضبط والحساب
            </button>
            <button type="button" onClick={() => go("qibla")}>
              <Navigation size={15} /> القبلة
            </button>
            <button type="button" onClick={() => go("calendar")}>
              <CalendarDays size={15} /> التقويم
            </button>
          </div>

          {prayerTab === "adhan" && (
            <div className="stack" style={{ gap: 10 }}>
              <div className="hScrollRow">
                <button className="primary" onClick={bell}>
                  <Bell size={16} />
                  {notifCfg.enabled ? "إيقاف" : "تفعيل"} التنبيهات
                </button>
                <button
                  onClick={() => {
                    playAdhanChime();
                    window.dispatchEvent(
                      new CustomEvent("adhan-trigger", {
                        detail: {
                          prayerName: "الظهر",
                          prayerIndex: 2,
                          timeLabel: fmt(times[2]),
                        },
                      }),
                    );
                  }}
                >
                  <Sun size={16} /> أذان نهاري
                </button>
                <button
                  onClick={() => {
                    playAdhanChime();
                    window.dispatchEvent(
                      new CustomEvent("adhan-trigger", {
                        detail: {
                          prayerName: "المغرب",
                          prayerIndex: 4,
                          timeLabel: fmt(times[4]),
                        },
                      }),
                    );
                  }}
                >
                  <Moon size={16} /> أذان ليلي
                </button>
                <button
                  className={notifCfg.sound ? "chipBtn activeIcon" : "chipBtn"}
                  onClick={() => updateNotif({ sound: !notifCfg.sound })}
                >
                  <Volume2 size={14} /> {notifCfg.sound ? "الصوت مفعّل" : "صامت"}
                </button>
                <select
                  aria-label="التذكير قبل الأذان"
                  value={notifCfg.preMinutes}
                  onChange={(e) =>
                    updateNotif({ preMinutes: Number(e.target.value) })
                  }
                >
                  <option value={0}>بدون تذكير مسبق</option>
                  <option value={5}>قبل 5 دقائق</option>
                  <option value={10}>قبل 10 دقائق</option>
                  <option value={15}>قبل 15 دقيقة</option>
                  <option value={20}>قبل 20 دقيقة</option>
                </select>
              </div>
              <div className="hScrollRow">
                {PRAYER_INDICES.map((i) => (
                  <button
                    key={i}
                    className={
                      notifCfg.prayers[i] ? "chipBtn activeIcon" : "chipBtn"
                    }
                    onClick={() =>
                      updateNotif({
                        prayers: {
                          ...notifCfg.prayers,
                          [i]: !notifCfg.prayers[i],
                        },
                      })
                    }
                  >
                    {notifCfg.prayers[i] && <Check size={13} />} {labels[i]}
                  </button>
                ))}
              </div>
              <AdhanVoicesPanel />
            </div>
          )}

          {prayerTab === "log" && (
            <div className="hScrollRow">
              {PRAYER_INDICES.map((i) => (
                <button
                  key={i}
                  className={dailyLog[i] ? "primary" : ""}
                  onClick={() => togglePrayerDone(i)}
                >
                  {dailyLog[i] && <Check size={15} />} {labels[i]}
                </button>
              ))}
            </div>
          )}

          {prayerTab === "calc" && (
            <div className="hScrollRow">
              <input
                type="date"
                aria-label="التاريخ الميلادي"
                value={cal}
                onChange={(e) => {
                  setCal(e.target.value);
                  setApiData(null);
                  setOffset(
                    e.target.value
                      ? Math.round(
                          (Date.parse(e.target.value) -
                            Date.parse(
                              new Date().toLocaleDateString("sv-SE", {
                                timeZone: s.city?.[3] || "Asia/Riyadh",
                              }),
                            )) /
                            86400000,
                        )
                      : 0,
                  );
                }}
              />
              <select
                aria-label="طريقة الحساب"
                value={method}
                onChange={(e) => {
                  setApiData(null);
                  put("user_preferences", {
                    ...s.user_preferences,
                    method: e.target.value,
                  });
                }}
              >
                {Object.entries(CALC_METHODS).map(([k, v]) => (
                  <option value={k} key={k}>
                    {v.label}
                  </option>
                ))}
              </select>
              <select
                aria-label="حساب العصر"
                value={madhab}
                onChange={(e) => {
                  setApiData(null);
                  put("user_preferences", {
                    ...s.user_preferences,
                    madhab: e.target.value,
                  });
                }}
              >
                <option value="Shafi">الجمهور (شافعي/مالكي/حنبلي)</option>
                <option value="Hanafi">المذهب الحنفي</option>
              </select>
              <button disabled={apiBusy} onClick={checkAlAdhan}>
                <RefreshCw size={15} className={apiBusy ? "spin" : ""} /> تحديث
              </button>
            </div>
          )}

          {recentPrayerIdx >= 0 && (
            <div className="between" style={{ flexWrap: "wrap", gap: 8 }}>
              <small>
                دخل وقت صلاة <strong>{labels[recentPrayerIdx]}</strong>
              </small>
              <button className="chipBtn" onClick={() => go("adhkar/4")}>
                أذكار بعد الصلاة
              </button>
            </div>
          )}

          {apiData && (
            <div className="panel stack">
              <strong>
                مقارنة المواقيت المباشرة ({apiData.hijriLabel || "محدّث"})
              </strong>
              <div className="tools">
                {apiData.times.map((t, idx) => (
                  <span className="tag" key={idx}>
                    {labels[idx]}: <b dir="ltr">{t}</b>
                  </span>
                ))}
              </div>
            </div>
          )}

          <p className="muted">
            تُحسب المواقيت محلياً وفق تقويم أم القرى ويمكن مقارنتها مباشرةً عند
            توفر الاتصال. التنبيهات تعمل أثناء فتح التطبيق. الشروق ليس صلاة.
          </p>
        </section>
      )}
    </>
  );
}

export function Compass() {
  const c = usePlace(),
    angle = QiblaService.getBearing(c[1], c[2]),
    distanceKm = QiblaService.getDistanceKm(c[1], c[2]),
    directionAr = QiblaService.getCompassDirectionAr(angle),
    [heading, setHeading] = useState<number | null>(null),
    [live, start] = useState(false),
    [sensorErr, setSensorErr] = useState("");

  useEffect(() => {
    if (!live) return;
    let received = false;
    const handle = (e: any) => {
      if (e.webkitCompassHeading != null) {
        received = true;
        setHeading(e.webkitCompassHeading);
        setSensorErr("");
      } else if (e.absolute && e.alpha != null) {
        received = true;
        setHeading(360 - e.alpha);
        setSensorErr("");
      }
    };
    const timer = setTimeout(() => {
      if (!received) {
        setSensorErr(
          "لم تصل قراءة مطلقة من مستشعر البوصلة على هذا الجهاز. وجّه أعلى الهاتف نحو الشمال الجغرافي يدوياً.",
        );
      }
    }, 3500);
    window.addEventListener("deviceorientationabsolute", handle);
    window.addEventListener("deviceorientation", handle);
    return () => {
      clearTimeout(timer);
      window.removeEventListener("deviceorientationabsolute", handle);
      window.removeEventListener("deviceorientation", handle);
    };
  }, [live]);

  return (
    <section className="panel centered stack">
      <div className="between">
        <Place />
        <small dir="ltr">
          {c[1].toFixed(3)}°, {c[2].toFixed(3)}°
        </small>
      </div>

      <div
        className="compass"
        style={{ transform: `rotate(${-Number(heading || 0)}deg)` }}
      >
        <span className="cardinal n">شمال</span>
        <span className="cardinal e">شرق</span>
        <span className="cardinal s">جنوب</span>
        <span className="cardinal w">غرب</span>
        <div
          className="qiblaNeedle"
          style={{ transform: `rotate(${angle}deg)` }}
          aria-hidden="true"
        >
          <span className="kaabaDot">🕋</span>
          <Navigation size={44} fill="currentColor" style={{ transform: "rotate(-45deg)" }} />
        </div>
      </div>

      <div>
        <h2>
          {angle.toFixed(1)}° باتجاه {directionAr}
        </h2>
        <p>
          المسافة إلى الكعبة المشرفة:{" "}
          <strong>{Math.round(distanceKm).toLocaleString("ar-EG")} كم</strong>
        </p>
      </div>

      <p>
        {heading !== null
          ? "المستشعر نشط • ضع الهاتف أفقياً وحرّكه على شكل رقم 8 بعيداً عن المعادن للمعايرة."
          : "البوصلة في الوضع الثابت • وجّه أعلى الشاشة نحو الشمال الحقيقي ثم اتجه نحو السهم الذهبي."}
      </p>

      {sensorErr && <div className="noticeBox">{sensorErr}</div>}

      {!live ? (
        <button
          className="primary"
          style={{ alignSelf: "center" }}
          onClick={async () => {
            try {
              const d = (window as any).DeviceOrientationEvent;
              if (!d) throw new Error("unsupported");
              if (
                d.requestPermission &&
                (await d.requestPermission()) !== "granted"
              )
                throw new Error("denied");
              setSensorErr("");
              start(true);
            } catch {
              setSensorErr(
                "المستشعر غير مدعوم أو لم يُمنح الإذن على هذا المتصفح. استخدم الاتجاه الموضح أعلاه.",
              );
              toast("المستشعر غير متاح");
            }
          }}
        >
          تشغيل مستشعر البوصلة التفاعلية
        </button>
      ) : (
        <button
          style={{ alignSelf: "center" }}
          onClick={() => {
            start(false);
            setHeading(null);
          }}
        >
          إيقاف المستشعر
        </button>
      )}
    </section>
  );
}
