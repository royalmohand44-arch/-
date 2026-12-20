import { useEffect } from "react";
import { Download, ExternalLink, Sparkles, X } from "lucide-react";
import { APP_VERSION } from "../config/version";
import { dismissUpdate, type UpdateInfo } from "../services/UpdateService";

export function UpdateModal({
  info,
  onClose,
}: {
  info: UpdateInfo;
  onClose: () => void;
}) {
  useEffect(() => {
    const onDismiss = (e: Event) => {
      if (info.mandatory) return;
      e.preventDefault();
      dismissUpdate(info.versionCode);
      onClose();
    };
    window.addEventListener("dismiss-overlay", onDismiss);
    return () => window.removeEventListener("dismiss-overlay", onDismiss);
  }, [info, onClose]);

  const handleLater = () => {
    dismissUpdate(info.versionCode);
    onClose();
  };

  return (
    <div
      className="updateModalOverlay"
      role="dialog"
      aria-modal="true"
      aria-label="تحديث جديد متوفر"
      dir="rtl"
      onClick={(e) => {
        if (!info.mandatory && e.target === e.currentTarget) handleLater();
      }}
    >
      <div className="panel updateModalCard stack">
        <div className="between" style={{ alignItems: "flex-start" }}>
          <div className="updateBadge">
            <Sparkles size={15} />
            تحديث جديد متوفر
          </div>
          {!info.mandatory && (
            <button
              type="button"
              className="icon"
              aria-label="إغلاق"
              onClick={handleLater}
            >
              <X size={18} />
            </button>
          )}
        </div>

        <div className="stack" style={{ gap: 6 }}>
          <h2 style={{ margin: 0 }}>الإصدار {info.version} جاهز للتنزيل</h2>
          <small className="muted">
            نسختك الحالية: {APP_VERSION} • النسخة الجديدة: {info.version}
          </small>
        </div>

        {info.notes.length > 0 && (
          <ul className="updateNotes">
            {info.notes.map((note, idx) => (
              <li key={idx}>{note}</li>
            ))}
          </ul>
        )}

        <div className="updateActions">
          <a
            href={info.apkUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="primary updateDownloadBtn"
          >
            <Download size={18} />
            تحميل التحديث الآن (APK)
          </a>

          <a
            href={info.releaseUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="updateSecondaryBtn"
          >
            <ExternalLink size={16} />
            فتح صفحة التحميل في المتصفح
          </a>

          {!info.mandatory && (
            <button
              type="button"
              className="updateLaterBtn"
              onClick={handleLater}
            >
              تذكيري لاحقاً
            </button>
          )}
        </div>

        <small className="muted" style={{ textAlign: "center", lineHeight: 1.7 }}>
          بعد تنزيل الملف اضغط عليه للتثبيت، ثم عد مباشرةً إلى التطبيق — جميع
          بياناتك وحسابك محفوظة بأمان.
        </small>
      </div>
    </div>
  );
}
