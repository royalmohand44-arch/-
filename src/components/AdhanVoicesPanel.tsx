import { useEffect, useState } from "react";
import { Check, Download, Play, Square, Trash2, Volume2 } from "lucide-react";
import { toast } from "../data";
import {
  ADHAN_VOICES,
  DEFAULT_ADHAN_ID,
  deleteAdhanVoice,
  downloadAdhanVoice,
  formatBytesMb,
  getDownloadedAdhanIds,
  getPlayingAdhanId,
  getSelectedAdhanId,
  playAdhanVoice,
  setSelectedAdhanId,
  stopAdhanVoice,
  type AdhanVoice,
} from "../services/AdhanAudioService";

export function AdhanVoicesPanel() {
  const [selectedId, setSelectedId] = useState(getSelectedAdhanId);
  const [downloaded, setDownloaded] = useState<Set<string>>(
    () => new Set([DEFAULT_ADHAN_ID]),
  );
  const [progress, setProgress] = useState<Record<string, number>>({});
  const [playingId, setPlayingId] = useState<string | null>(getPlayingAdhanId);

  useEffect(() => {
    let alive = true;
    getDownloadedAdhanIds().then((set) => {
      if (alive) setDownloaded(set);
    });
    const onState = (e: Event) => {
      const id = (e as CustomEvent<{ playingId: string | null }>).detail
        ?.playingId;
      setPlayingId(id ?? null);
    };
    window.addEventListener("adhan-audio-state", onState);
    return () => {
      alive = false;
      window.removeEventListener("adhan-audio-state", onState);
    };
  }, []);

  const handleDownload = async (voice: AdhanVoice) => {
    if (progress[voice.id] !== undefined) return;
    setProgress((p) => ({ ...p, [voice.id]: 1 }));
    const ok = await downloadAdhanVoice(voice, (pct) => {
      setProgress((p) => ({ ...p, [voice.id]: pct }));
    });
    setProgress((p) => {
      const next = { ...p };
      delete next[voice.id];
      return next;
    });
    if (ok) {
      setDownloaded((prev) => new Set([...prev, voice.id]));
      toast(`تم تحميل أذان ${voice.name}`);
    } else {
      toast("تعذر التحميل، تأكد من الاتصال بالإنترنت");
    }
  };

  const handleSelect = (voice: AdhanVoice) => {
    setSelectedAdhanId(voice.id);
    setSelectedId(voice.id);
    toast(`تم اختيار أذان ${voice.name}`);
  };

  const handleDelete = async (voice: AdhanVoice) => {
    await deleteAdhanVoice(voice.id);
    const next = await getDownloadedAdhanIds();
    setDownloaded(next);
    setSelectedId(getSelectedAdhanId());
    toast(`تم حذف أذان ${voice.name}`);
  };

  const handleTogglePlay = async (voice: AdhanVoice) => {
    if (playingId === voice.id) {
      stopAdhanVoice();
      return;
    }
    const ok = await playAdhanVoice(voice.id);
    if (!ok) toast("اضغط مرة أخرى لتشغيل الصوت");
  };

  return (
    <div className="panel stack adhanVoicesPanel">
      <div className="between" style={{ gap: 8 }}>
        <div className="stack" style={{ gap: 2 }}>
          <h3 style={{ margin: 0, display: "flex", alignItems: "center", gap: 6 }}>
            <Volume2 size={18} /> أصوات الأذان
          </h3>
          <small className="muted">
            ناصر القطامي مُدمج مع التطبيق ويعمل بدون إنترنت — ويمكنك تحميل أي
            صوت آخر براحتك.
          </small>
        </div>
      </div>

      <div className="adhanVoicesList">
        {ADHAN_VOICES.map((voice) => {
          const isReady = voice.bundled || downloaded.has(voice.id);
          const isActive = selectedId === voice.id;
          const isPlaying = playingId === voice.id;
          const pct = progress[voice.id];
          const downloading = pct !== undefined;

          return (
            <div
              key={voice.id}
              className={`adhanVoiceRow ${isActive ? "active" : ""}`}
            >
              <button
                type="button"
                className={`icon adhanPlayBtn ${isPlaying ? "playing" : ""}`}
                disabled={!isReady}
                aria-label={isPlaying ? "إيقاف المعاينة" : "تشغيل المعاينة"}
                title={isReady ? (isPlaying ? "إيقاف" : "معاينة") : "حمّل الصوت أولاً"}
                onClick={() => handleTogglePlay(voice)}
              >
                {isPlaying ? <Square size={15} /> : <Play size={15} />}
              </button>

              <div className="adhanVoiceMeta">
                <strong>{voice.name}</strong>
                <small className="muted">
                  {voice.bundled
                    ? "مُدمج • يعمل بدون إنترنت"
                    : isReady
                      ? `محمّل • ${formatBytesMb(voice.sizeBytes)}`
                      : formatBytesMb(voice.sizeBytes)}
                  {voice.fajr ? " • فجر" : ""}
                </small>
              </div>

              <div className="adhanVoiceActions">
                {isReady ? (
                  <>
                    <button
                      type="button"
                      className={`pillBtn ${isActive ? "primary" : ""}`}
                      onClick={() => handleSelect(voice)}
                    >
                      {isActive ? (
                        <>
                          <Check size={14} /> مُفعّل
                        </>
                      ) : (
                        "اختيار"
                      )}
                    </button>
                    {!voice.bundled && (
                      <button
                        type="button"
                        className="icon"
                        aria-label={`حذف ${voice.name}`}
                        title="حذف الملف المحمّل"
                        onClick={() => handleDelete(voice)}
                      >
                        <Trash2 size={15} />
                      </button>
                    )}
                  </>
                ) : (
                  <button
                    type="button"
                    className="pillBtn"
                    disabled={downloading}
                    onClick={() => handleDownload(voice)}
                  >
                    <Download size={14} />
                    {downloading ? `${pct}%` : "تحميل"}
                  </button>
                )}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}
