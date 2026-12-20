import { useState, type FormEvent } from "react";
import { LogIn, UserPlus, ArrowLeft } from "lucide-react";
import { db, toast } from "../data";
import { DatabaseService } from "../services";

export function AuthGate({
  onAuthenticated,
  onGuest,
}: {
  onAuthenticated: (email: string) => void;
  onGuest: () => void;
}) {
  const [mode, setMode] = useState<"signin" | "signup">("signin");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [info, setInfo] = useState("");

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError("");
    setInfo("");

    if (!db) {
      onGuest();
      return;
    }

    const cleanEmail = email.trim();
    if (!cleanEmail || !password) {
      setError("يرجى إدخال البريد الإلكتروني وكلمة المرور.");
      return;
    }
    if (mode === "signup" && password.length < 6) {
      setError("يجب أن تتكون كلمة المرور من 6 أحرف على الأقل.");
      return;
    }

    setBusy(true);
    try {
      if (mode === "signin") {
        const { data, error: err } = await db.auth.signInWithPassword({
          email: cleanEmail,
          password,
        });
        if (err) throw err;
        if (data.user) {
          await DatabaseService.switchOwner(data.user.id, true);
          localStorage.removeItem("taaa_guest_mode");
          toast("أهلاً بك في طاعة");
          onAuthenticated(data.user.email || cleanEmail);
        }
      } else {
        const { data, error: err } = await db.auth.signUp({
          email: cleanEmail,
          password,
        });
        if (err) throw err;
        if (data.session?.user) {
          await DatabaseService.switchOwner(data.session.user.id, true);
          localStorage.removeItem("taaa_guest_mode");
          toast("تم إنشاء حسابك بنجاح");
          onAuthenticated(data.session.user.email || cleanEmail);
        } else {
          setInfo("تم إنشاء الحساب. تحقق من بريدك الإلكتروني لتأكيد الدخول.");
        }
      }
    } catch (err: any) {
      const msg = String(err?.message || "");
      if (msg.includes("Invalid login")) {
        setError("البريد الإلكتروني أو كلمة المرور غير صحيحة.");
      } else if (msg.includes("already registered")) {
        setError("هذا البريد الإلكتروني مسجل مسبقاً. جرّب تسجيل الدخول.");
      } else {
        setError(msg || "تعذر إتمام العملية الآن. حاول مرة أخرى.");
      }
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="authGate" dir="rtl">
      <div className="panel authCard stack">
        <div className="authBrand">
          <img src="/logo.svg" alt="طاعة" width={68} height={68} />
          <h1>طاعة</h1>
          <small className="muted">رفيقك اليومي للقرآن والذكر والصلاة</small>
        </div>

        <div className="authTabs" role="tablist" aria-label="خيارات الحساب">
          <button
            type="button"
            role="tab"
            aria-selected={mode === "signin"}
            className={mode === "signin" ? "active" : ""}
            onClick={() => {
              setMode("signin");
              setError("");
              setInfo("");
            }}
          >
            تسجيل الدخول
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={mode === "signup"}
            className={mode === "signup" ? "active" : ""}
            onClick={() => {
              setMode("signup");
              setError("");
              setInfo("");
            }}
          >
            إنشاء حساب
          </button>
        </div>

        <form className="stack" onSubmit={handleSubmit}>
          <label className="stack" style={{ gap: 6 }}>
            <small>البريد الإلكتروني</small>
            <input
              type="email"
              dir="ltr"
              autoComplete="email"
              placeholder="name@example.com"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              required
            />
          </label>
          <label className="stack" style={{ gap: 6 }}>
            <small>كلمة المرور</small>
            <input
              type="password"
              dir="ltr"
              autoComplete={mode === "signin" ? "current-password" : "new-password"}
              placeholder={mode === "signup" ? "6 أحرف على الأقل" : "••••••••"}
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              required
            />
          </label>

          {error && <div className="authError">{error}</div>}
          {info && <div className="authInfo">{info}</div>}

          <button
            type="submit"
            className="primary"
            disabled={busy}
            style={{ width: "100%", justifyContent: "center", padding: "12px" }}
          >
            {mode === "signin" ? <LogIn size={18} /> : <UserPlus size={18} />}
            {busy
              ? "جارٍ المتابعة…"
              : mode === "signin"
                ? "دخول"
                : "إنشاء الحساب"}
          </button>
        </form>

        <button
          type="button"
          className="authGuestBtn"
          onClick={() => {
            localStorage.setItem("taaa_guest_mode", "1");
            onGuest();
          }}
        >
          المتابعة كضيف (بدون حساب)
          <ArrowLeft size={16} />
        </button>
      </div>
    </div>
  );
}
