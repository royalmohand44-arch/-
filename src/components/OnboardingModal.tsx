import { useState } from "react";
import { LocateFixed, MapPin, BookOpen, Check } from "lucide-react";
import { put, toast, useStore } from "../data";
import { CITIES, type CityTuple } from "../services";

const WIRD_OPTIONS = [
  { pages: 2, label: "صفحتان يومياً", hint: "مناسب للبداية الهادئة" },
  { pages: 4, label: "4 صفحات يومياً", hint: "نحو ختمة كل 5 أشهر" },
  { pages: 20, label: "جزء كامل يومياً", hint: "ختمة في 30 يوماً" },
];

export function OnboardingModal({ onDone }: { onDone: () => void }) {
  const s = useStore();
  const initialCity = (Array.isArray(s.city) ? s.city : CITIES[0]) as CityTuple;
  const [city, setCity] = useState<CityTuple>(initialCity);
  const [wird, setWird] = useState<number>(
    Number(s.user_preferences?.dailyWird || 4),
  );
  const [query, setQuery] = useState("");
  const [locating, setLocating] = useState(false);

  const filtered = query.trim()
    ? CITIES.filter((c) => c[0].includes(query.trim()))
    : CITIES.slice(0, 8);

  function locateGps() {
    if (!navigator.geolocation) {
      toast("المتصفح لا يدعم تحديد الموقع تلقائياً");
      return;
    }
    setLocating(true);
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const tz = Intl.DateTimeFormat().resolvedOptions().timeZone || "Asia/Riyadh";
        setCity([
          "موقعي الحالي",
          Number(pos.coords.latitude.toFixed(4)),
          Number(pos.coords.longitude.toFixed(4)),
          tz,
        ]);
        setLocating(false);
        toast("تم تحديد موقعك بنجاح");
      },
      () => {
        setLocating(false);
        toast("تعذر تحديد الموقع، اختر مدينتك من القائمة");
      },
      { timeout: 8000 },
    );
  }

  function finish() {
    put("city", city);
    put("user_preferences", {
      ...(s.user_preferences || {}),
      dailyWird: wird,
    });
    localStorage.setItem("taaa_onboarded", "1");
    toast("تم حفظ تفضيلاتك — أهلاً بك في طاعة");
    onDone();
  }

  return (
    <div className="onboardingOverlay" role="dialog" aria-modal="true" aria-label="إعداد سريع">
      <div className="panel authCard stack" style={{ maxWidth: 460 }}>
        <div className="authBrand">
          <img src="/logo.svg" alt="" width={54} height={54} />
          <h2 style={{ margin: "4px 0 0", fontSize: "1.35rem" }}>إعداد سريع في خطوة واحدة</h2>
          <small className="muted">لضبط مواقيت الصلاة والقبلة ووردك اليومي</small>
        </div>

        <div className="fieldGroup">
          <div className="between">
            <strong style={{ display: "inline-flex", alignItems: "center", gap: 6 }}>
              <MapPin size={16} color="var(--main)" /> مدينتك الحالية
            </strong>
            <button
              type="button"
              className="chipBtn"
              disabled={locating}
              onClick={locateGps}
            >
              <LocateFixed size={14} /> {locating ? "جارٍ التحديد…" : "تحديد تلقائي"}
            </button>
          </div>
          <input
            type="search"
            placeholder="ابحث عن مدينتك (مثل: القاهرة، الرياض، مكة)…"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
          />
          <div className="tools" style={{ flexWrap: "wrap", gap: 6 }}>
            {filtered.map((c) => {
              const selected = city[0] === c[0];
              return (
                <button
                  key={c[0]}
                  type="button"
                  className={selected ? "primary" : "chipBtn"}
                  onClick={() => setCity(c as CityTuple)}
                >
                  {selected && <Check size={14} />}
                  {c[0]}
                </button>
              );
            })}
          </div>
          <small className="muted">المدينة المختارة: <strong>{city[0]}</strong></small>
        </div>

        <div className="fieldGroup">
          <strong style={{ display: "inline-flex", alignItems: "center", gap: 6 }}>
            <BookOpen size={16} color="var(--main)" /> وردك اليومي من القرآن
          </strong>
          <div className="stack" style={{ gap: 8 }}>
            {WIRD_OPTIONS.map((opt) => {
              const active = wird === opt.pages;
              return (
                <button
                  key={opt.pages}
                  type="button"
                  className={`panel moreRow ${active ? "selectedWird" : ""}`}
                  style={{
                    padding: "10px 14px",
                    borderColor: active ? "var(--main)" : undefined,
                    background: active ? "var(--soft)" : undefined,
                  }}
                  onClick={() => setWird(opt.pages)}
                >
                  <span className="moreText">
                    <strong>{opt.label}</strong>
                    <small>{opt.hint}</small>
                  </span>
                  {active && <Check size={18} color="var(--main)" />}
                </button>
              );
            })}
          </div>
        </div>

        <div className="stack" style={{ gap: 8 }}>
          <button
            type="button"
            className="primary"
            style={{ width: "100%", justifyContent: "center", padding: "12px" }}
            onClick={finish}
          >
            ابدأ رحلتك الآن
          </button>
          <button
            type="button"
            className="authGuestBtn"
            onClick={() => {
              localStorage.setItem("taaa_onboarded", "1");
              onDone();
            }}
          >
            تخطي الآن
          </button>
        </div>
      </div>
    </div>
  );
}
