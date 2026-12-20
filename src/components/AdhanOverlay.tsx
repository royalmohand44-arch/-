import { useEffect, useState } from "react";
import { Volume2, VolumeX, X } from "lucide-react";
import {
  getAdhanVoice,
  getPlayingAdhanId,
  getSelectedAdhanId,
  playAdhanVoice,
  stopAdhanVoice,
} from "../services/AdhanAudioService";

export interface AdhanEventDetail {
  prayerName: string;
  prayerIndex: number; // 0=Fajr, 2=Dhuhr, 3=Asr, 4=Maghrib, 5=Isha
  timeLabel: string;
  dateLabel?: string;
}

export function isNightPrayer(prayerIndex: number) {
  return prayerIndex === 0 || prayerIndex === 4 || prayerIndex === 5;
}

export function AdhanOverlay({
  detail,
  onClose,
}: {
  detail: AdhanEventDetail;
  onClose: () => void;
}) {
  const [clock, setClock] = useState(() =>
    new Date().toLocaleTimeString("ar-EG-u-nu-latn", {
      hour: "2-digit",
      minute: "2-digit",
      hour12: true,
    }),
  );
  const [playing, setPlaying] = useState(() => Boolean(getPlayingAdhanId()));
  const selectedVoice = getAdhanVoice(getSelectedAdhanId());

  const handleClose = () => {
    stopAdhanVoice();
    onClose();
  };

  useEffect(() => {
    const t = setInterval(() => {
      setClock(
        new Date().toLocaleTimeString("ar-EG-u-nu-latn", {
          hour: "2-digit",
          minute: "2-digit",
          hour12: true,
        }),
      );
    }, 1000);
    const onState = (e: Event) => {
      const id = (e as CustomEvent<{ playingId: string | null }>).detail
        ?.playingId;
      setPlaying(Boolean(id));
    };
    const dismiss = (e: Event) => {
      e.preventDefault();
      stopAdhanVoice();
      onClose();
    };
    const esc = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        stopAdhanVoice();
        onClose();
      }
    };
    window.addEventListener("adhan-audio-state", onState);
    window.addEventListener("dismiss-overlay", dismiss);
    window.addEventListener("keydown", esc);
    return () => {
      clearInterval(t);
      window.removeEventListener("adhan-audio-state", onState);
      window.removeEventListener("dismiss-overlay", dismiss);
      window.removeEventListener("keydown", esc);
    };
  }, [onClose]);

  const night = isNightPrayer(detail.prayerIndex);
  const bg = night ? "/adhan-night.jpg" : "/adhan-day.jpg";

  return (
    <div
      className="adhanOverlay"
      role="dialog"
      aria-modal="true"
      aria-label={`حان وقت أذان ${detail.prayerName}`}
      style={{ backgroundImage: `url(${bg})` }}
    >
      <div className="adhanScrim" />
      <div className="adhanContent">
        <div className="adhanTop">
          <span className="adhanClock">{clock}</span>
          <button
            className="adhanCloseIcon"
            aria-label="إغلاق شاشة الأذان"
            onClick={handleClose}
          >
            <X size={22} />
          </button>
        </div>

        <div className="adhanCenter">
          <p className="adhanKicker">حَيَّ عَلَى الصَّلَاةِ</p>
          <h1>حان وقت صلاة {detail.prayerName}</h1>
          <div className="adhanTimePill">{detail.timeLabel}</div>
          {detail.dateLabel && (
            <small className="adhanDate">{detail.dateLabel}</small>
          )}
          <small className="adhanDate" style={{ opacity: 0.9 }}>
            بصوت: {selectedVoice.name}
          </small>
          <p className="adhanDua">
            اللَّهُمَّ رَبَّ هَٰذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ
            الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ
          </p>
        </div>

        <div className="adhanActions" style={{ gap: 10, flexWrap: "wrap" }}>
          <button
            className="adhanBtn"
            onClick={() => {
              if (playing) stopAdhanVoice();
              else void playAdhanVoice();
            }}
          >
            {playing ? (
              <>
                <VolumeX size={18} /> إيقاف الصوت
              </>
            ) : (
              <>
                <Volume2 size={18} /> تشغيل الأذان
              </>
            )}
          </button>
          <button className="adhanBtn" onClick={handleClose}>
            <X size={18} /> إغلاق
          </button>
        </div>
      </div>
    </div>
  );
}
