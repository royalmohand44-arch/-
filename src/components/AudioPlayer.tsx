import { useEffect, useMemo, useState } from "react";
import {
  Check,
  Download,
  Headphones,
  ListMusic,
  Moon,
  Pause,
  Play,
  Plus,
  Radio,
  Repeat,
  Repeat1,
  Search,
  SkipBack,
  SkipForward,
  Trash2,
  Volume2,
  VolumeX,
  X,
  Loader2,
} from "lucide-react";
import {
  AudioService,
  AYAH_RECITERS,
  DatabaseService,
  toast,
  useAudioState,
  useStore,
  type AudioPlaylist,
  type AudioTrack,
  type MP3Reciter,
  type SleepTimerMode,
  type Surah,
} from "../services";
import { norm } from "../data";

function formatTime(sec: number): string {
  if (!isFinite(sec) || sec <= 0) return "0:00";
  const m = Math.floor(sec / 60);
  const s = Math.floor(sec % 60);
  return `${m}:${String(s).padStart(2, "0")}`;
}

export function PersistentAudioBar() {
  const a = useAudioState();
  const [sleepLabel, setSleepLabel] = useState("");

  useEffect(() => {
    if (!a.sleepEndsAt) {
      setSleepLabel(a.sleepMode === "track" ? "نهاية المقطع" : "");
      return;
    }
    const tick = () => {
      const rem = Math.max(0, Math.ceil((a.sleepEndsAt! - Date.now()) / 60_000));
      setSleepLabel(`${rem} د`);
    };
    tick();
    const id = window.setInterval(tick, 15_000);
    return () => window.clearInterval(id);
  }, [a.sleepEndsAt, a.sleepMode]);

  if (!a.track) return null;

  return (
    <div className="audioBar" role="region" aria-label="المشغل الصوتي">
      <div className="audioBarInner">
        <div className="audioMeta">
          <button
            className="audioPlayBtn"
            title={a.playing ? "إيقاف مؤقت" : "تشغيل"}
            onClick={() => AudioService.togglePlay()}
          >
            {a.loading ? (
              <Loader2 size={20} className="spin" />
            ) : a.playing ? (
              <Pause size={20} />
            ) : (
              <Play size={20} />
            )}
          </button>
          <div className="audioText">
            <strong>{a.track.title}</strong>
            <small>
              {a.error || a.track.subtitle}
              {sleepLabel ? ` • ⏱ ${sleepLabel}` : ""}
              {a.loopLimit > 0 ? ` • تكرار ${a.loopsCompleted + 1}/${a.loopLimit}` : ""}
            </small>
          </div>
        </div>

        <div className="audioSeekWrap">
          <span dir="ltr">{formatTime(a.currentTime)}</span>
          <input
            type="range"
            aria-label="شريط التقدم الصوتي"
            min={0}
            max={a.duration || 100}
            step={0.5}
            value={Math.min(a.currentTime, a.duration || 100)}
            onChange={(e) => AudioService.seek(Number(e.target.value))}
          />
          <span dir="ltr">{formatTime(a.duration)}</span>
        </div>

        <div className="audioBtns">
          <button
            className="icon sm"
            title="السابق"
            disabled={a.queueIndex <= 0}
            onClick={() => AudioService.prev()}
          >
            <SkipForward size={16} />
          </button>
          <button
            className="icon sm"
            title="التالي"
            disabled={a.queueIndex + 1 >= a.queue.length && a.repeat !== "all"}
            onClick={() => AudioService.next()}
          >
            <SkipBack size={16} />
          </button>
          <button
            className={`icon sm ${a.repeat !== "off" ? "activeIcon" : ""}`}
            title={
              a.repeat === "off"
                ? "تكرار: إيقاف"
                : a.repeat === "one"
                  ? "تكرار المقطع"
                  : "تكرار القائمة"
            }
            onClick={() => AudioService.cycleRepeat()}
          >
            {a.repeat === "one" ? <Repeat1 size={16} /> : <Repeat size={16} />}
          </button>
          <select
            className="audioRate"
            aria-label="سرعة التشغيل"
            value={a.rate}
            onChange={(e) => AudioService.setRate(Number(e.target.value))}
          >
            {[0.75, 1, 1.25, 1.5].map((r) => (
              <option key={r} value={r}>
                {r}x
              </option>
            ))}
          </select>
          <select
            className="audioRate hideMobile"
            aria-label="مؤقت النوم"
            title="مؤقت النوم"
            value={String(a.sleepMode)}
            onChange={(e) => {
              const v = e.target.value;
              const mode: SleepTimerMode =
                v === "off" || v === "track" ? v : (Number(v) as 15 | 30 | 60);
              AudioService.setSleepTimer(mode);
              toast(
                mode === "off"
                  ? "تم إيقاف مؤقت النوم"
                  : mode === "track"
                    ? "سيتوقف التشغيل عند نهاية المقطع"
                    : `سيتوقف التشغيل بعد ${mode} دقيقة`,
              );
            }}
          >
            <option value="off">مؤقت</option>
            <option value="track">نهاية المقطع</option>
            <option value="15">15 د</option>
            <option value="30">30 د</option>
            <option value="60">60 د</option>
          </select>
          <button
            className="icon sm hideMobile"
            title={a.muted ? "إلغاء الكتم" : "كتم"}
            onClick={() => AudioService.toggleMute()}
          >
            {a.muted || a.volume === 0 ? (
              <VolumeX size={16} />
            ) : (
              <Volume2 size={16} />
            )}
          </button>
          <input
            className="audioVol hideMobile"
            type="range"
            aria-label="مستوى الصوت"
            min={0}
            max={1}
            step={0.05}
            value={a.muted ? 0 : a.volume}
            onChange={(e) => AudioService.setVolume(Number(e.target.value))}
          />
          <button
            className="icon sm"
            title="إغلاق المشغل"
            onClick={() => AudioService.stopAndClose()}
          >
            <X size={16} />
          </button>
        </div>
      </div>
    </div>
  );
}

export function AudioLibrary({ q }: { q: Surah[] }) {
  const s = useStore();
  const playlists: AudioPlaylist[] = s.playlists || [];
  const lastAudio = s.user_preferences?.lastAudio;
  const [tab, setTab] = useState<"mp3" | "ayah" | "radio" | "playlists">("mp3");
  const [reciters, setReciters] = useState<MP3Reciter[]>([]);
  const [loading, setLoading] = useState(false);
  const [loadErr, setLoadErr] = useState(false);
  const [query, setQuery] = useState("");
  const [surahQuery, setSurahQuery] = useState("");
  const [selectedReciterId, setSelectedReciterId] = useState<number>(0);
  const [selectedMoshafIdx, setSelectedMoshafIdx] = useState<number>(0);
  const [ayahReciterId, setAyahReciterId] = useState<string>(
    s.user_preferences?.voice || AYAH_RECITERS[0].id,
  );
  const [newPlaylistName, setNewPlaylistName] = useState("");
  const [cachedUrls, setCachedUrls] = useState<Set<string>>(new Set());
  const [downloadingUrl, setDownloadingUrl] = useState<string>("");
  const [rangeSurahId, setRangeSurahId] = useState<number>(1);
  const [rangeFrom, setRangeFrom] = useState<number>(1);
  const [rangeTo, setRangeTo] = useState<number>(7);
  const [rangeRepeat, setRangeRepeat] = useState<number>(3);

  useEffect(() => {
    AudioService.listCachedUrls().then(setCachedUrls);
  }, []);

  async function toggleOfflineSurah(sr: Surah) {
    if (!activeMoshaf) return;
    const url = AudioService.buildSurahUrl(activeMoshaf.server, sr.id);
    if (cachedUrls.has(url)) {
      await AudioService.removeCachedTrack(url);
      setCachedUrls((prev) => {
        const next = new Set(prev);
        next.delete(url);
        return next;
      });
      toast(`تم حذف سورة ${sr.name} من التخزين المحلي`);
      return;
    }
    setDownloadingUrl(url);
    try {
      await AudioService.downloadTrack(url);
      setCachedUrls((prev) => new Set(prev).add(url));
      toast(`تم حفظ سورة ${sr.name} للاستماع دون إنترنت`);
    } catch (err: any) {
      toast(err?.message || "تعذر تنزيل السورة للاستماع دون إنترنت");
    } finally {
      setDownloadingUrl("");
    }
  }

  function playAyahRange() {
    const surah = q.find((x) => x.id === rangeSurahId);
    if (!surah) return;
    const start = Math.max(1, Math.min(rangeFrom, surah.verses.length));
    const end = Math.max(start, Math.min(rangeTo, surah.verses.length));
    const rec =
      AYAH_RECITERS.find((r) => r.id === ayahReciterId) || AYAH_RECITERS[0];
    const queue: AudioTrack[] = surah.verses
      .filter((v) => v.id >= start && v.id <= end)
      .map((v) => ({
        url: AudioService.buildAyahUrl(rec.id, v.num),
        title: `سورة ${surah.name} • آية ${v.id}`,
        subtitle: `${rec.name} • نطاق ${start}-${end}`,
        mode: "ayah",
        surahId: surah.id,
        ayahNum: v.num,
        reciterId: rec.id,
      }));
    if (!queue.length) return;
    AudioService.playTrack(queue[0], queue, 0, {
      repeat: rangeRepeat === 1 ? "off" : "all",
      loopLimit: rangeRepeat === 0 ? 0 : rangeRepeat === 1 ? 0 : rangeRepeat,
      resetLoops: true,
    });
    toast(
      rangeRepeat === 0
        ? `تشغيل متكرر مستمر للآيات ${start}–${end}`
        : `تشغيل الآيات ${start}–${end} (${rangeRepeat} مرات)`,
    );
  }

  useEffect(() => {
    let live = true;
    setLoading(true);
    setLoadErr(false);
    AudioService.fetchMP3Reciters()
      .then((list) => {
        if (!live) return;
        setReciters(list);
        const preferred =
          list.find((r) => r.name.includes("العفاسي")) ||
          list.find((r) => r.name.includes("الحصري")) ||
          list[0];
        if (preferred) setSelectedReciterId(preferred.id);
      })
      .catch(() => {
        if (live) setLoadErr(true);
      })
      .finally(() => {
        if (live) setLoading(false);
      });
    return () => {
      live = false;
    };
  }, []);

  const filteredReciters = useMemo(() => {
    const t = norm(query);
    if (!t) return reciters.slice(0, 60);
    return reciters
      .filter((r) => norm(r.name).includes(t))
      .slice(0, 60);
  }, [reciters, query]);

  const activeReciter = reciters.find((r) => r.id === selectedReciterId);
  const activeMoshaf =
    activeReciter?.moshaf[selectedMoshafIdx] || activeReciter?.moshaf[0];

  const availableSurahIds = useMemo(() => {
    if (!activeMoshaf) return new Set<number>();
    return new Set(
      activeMoshaf.surah_list
        .split(",")
        .map((x) => Number(x.trim()))
        .filter((x) => x >= 1 && x <= 114),
    );
  }, [activeMoshaf]);

  const filteredSurahs = useMemo(() => {
    const t = norm(surahQuery);
    return q.filter(
      (sr) => !t || norm(sr.name).includes(t) || String(sr.id) === t,
    );
  }, [q, surahQuery]);

  function playMP3Surah(surahId: number) {
    if (!activeReciter || !activeMoshaf) return;
    const queue: AudioTrack[] = q
      .filter((sr) => availableSurahIds.has(sr.id))
      .map((sr) => ({
        url: AudioService.buildSurahUrl(activeMoshaf.server, sr.id),
        title: `سورة ${sr.name}`,
        subtitle: `${activeReciter.name} • ${activeMoshaf.name}`,
        mode: "surah",
        surahId: sr.id,
        reciterId: String(activeReciter.id),
      }));
    const idx = queue.findIndex((t) => t.surahId === surahId);
    if (idx >= 0) AudioService.playTrack(queue[idx], queue, idx);
  }

  function playSurahAyahs(surah: Surah) {
    const rec =
      AYAH_RECITERS.find((r) => r.id === ayahReciterId) || AYAH_RECITERS[0];
    const queue: AudioTrack[] = surah.verses.map((v) => ({
      url: AudioService.buildAyahUrl(rec.id, v.num),
      title: `سورة ${surah.name} • آية ${v.id}`,
      subtitle: `${rec.name} • ${rec.riwayah}`,
      mode: "ayah",
      surahId: surah.id,
      ayahNum: v.num,
      reciterId: rec.id,
    }));
    AudioService.playTrack(queue[0], queue, 0);
  }

  function createPlaylist() {
    const name = newPlaylistName.trim();
    if (!name) return;
    const next: AudioPlaylist = {
      id: "pl-" + Date.now(),
      name,
      reciterId: activeReciter ? String(activeReciter.id) : ayahReciterId,
      items: [],
      createdAt: new Date().toISOString(),
    };
    DatabaseService.put("playlists", [next, ...playlists]);
    setNewPlaylistName("");
    toast("تم إنشاء قائمة التشغيل");
  }

  function addSurahToPlaylist(plId: string, surah: Surah) {
    const updated = playlists.map((p) => {
      if (p.id !== plId) return p;
      if (p.items.some((it) => it.surahId === surah.id)) return p;
      return {
        ...p,
        items: [...p.items, { surahId: surah.id, name: surah.name }],
      };
    });
    DatabaseService.put("playlists", updated);
    toast(`أضيفت سورة ${surah.name} إلى القائمة`);
  }

  function removePlaylist(plId: string) {
    DatabaseService.put(
      "playlists",
      playlists.filter((p) => p.id !== plId),
    );
    toast("تم حذف القائمة");
  }

  function playPlaylist(pl: AudioPlaylist) {
    if (!pl.items.length) return toast("القائمة فارغة");
    const mp3Rec =
      reciters.find((r) => String(r.id) === pl.reciterId) || activeReciter;
    if (mp3Rec?.moshaf[0]) {
      const m = mp3Rec.moshaf[0];
      const queue: AudioTrack[] = pl.items.map((it) => ({
        url: AudioService.buildSurahUrl(m.server, it.surahId),
        title: `سورة ${it.name}`,
        subtitle: `${mp3Rec.name} • ${pl.name}`,
        mode: "surah",
        surahId: it.surahId,
        reciterId: String(mp3Rec.id),
      }));
      AudioService.playTrack(queue[0], queue, 0);
    } else {
      const surah = q.find((x) => x.id === pl.items[0].surahId);
      if (surah) playSurahAyahs(surah);
    }
  }

  return (
    <div className="stack">
      {lastAudio && (
        <div className="panel between">
          <div>
            <small>آخر موضع استماع</small>
            <h3>{lastAudio.title}</h3>
            <small>{lastAudio.subtitle}</small>
          </div>
          <button
            className="primary"
            onClick={() =>
              AudioService.playTrack({
                url: lastAudio.url,
                title: lastAudio.title,
                subtitle: lastAudio.subtitle,
                mode: lastAudio.mode || "surah",
                surahId: lastAudio.surahId,
                reciterId: lastAudio.reciterId,
              })
            }
          >
            <Play size={17} /> استكمال الاستماع
          </button>
        </div>
      )}

      <div className="tools">
        <button
          className={tab === "mp3" ? "primary" : ""}
          onClick={() => setTab("mp3")}
        >
          <Headphones size={17} /> السور كاملة
        </button>
        <button
          className={tab === "ayah" ? "primary" : ""}
          onClick={() => setTab("ayah")}
        >
          <Play size={17} /> تلاوة آية بآية
        </button>
        <button
          className={tab === "radio" ? "primary" : ""}
          onClick={() => setTab("radio")}
        >
          <Radio size={17} /> إذاعات مباشرة
        </button>
        <button
          className={tab === "playlists" ? "primary" : ""}
          onClick={() => setTab("playlists")}
        >
          <ListMusic size={17} /> قوائم التشغيل ({playlists.length})
        </button>
      </div>

      {tab === "mp3" && (
        <div className="stack">
          <div className="panel stack">
            <div className="field">
              <Search size={18} />
              <input
                type="search"
                placeholder="ابحث باسم القارئ…"
                value={query}
                onChange={(e) => setQuery(e.target.value)}
              />
            </div>
            {loading && <small>جارٍ تحميل قائمة القراء…</small>}
            {loadErr && (
              <div className="noticeBox">
                تعذر تحميل قائمة القراء حالياً. يمكنك استخدام تبويب «تلاوة آية بآية» مباشرة أو إعادة المحاولة.
              </div>
            )}
            {!!reciters.length && (
              <div className="tools">
                <label className="grow">
                  <small>القارئ</small>
                  <select
                    value={selectedReciterId}
                    onChange={(e) => {
                      setSelectedReciterId(Number(e.target.value));
                      setSelectedMoshafIdx(0);
                    }}
                  >
                    {filteredReciters.map((r) => (
                      <option key={r.id} value={r.id}>
                        {r.name}
                      </option>
                    ))}
                  </select>
                </label>
                {activeReciter && activeReciter.moshaf.length > 0 && (
                  <label className="grow">
                    <small>الرواية / المصحف</small>
                    <select
                      value={selectedMoshafIdx}
                      onChange={(e) =>
                        setSelectedMoshafIdx(Number(e.target.value))
                      }
                    >
                      {activeReciter.moshaf.map((m, idx) => (
                        <option key={m.id} value={idx}>
                          {m.name} ({m.surah_total} سورة)
                        </option>
                      ))}
                    </select>
                  </label>
                )}
              </div>
            )}
          </div>

          {activeMoshaf && (
            <>
              <input
                type="search"
                placeholder="تصفية السور المتاحة…"
                value={surahQuery}
                onChange={(e) => setSurahQuery(e.target.value)}
              />
              <div className="gridList">
                {filteredSurahs
                  .filter((sr) => availableSurahIds.has(sr.id))
                  .map((sr) => (
                    <div className="panel surahCard" key={sr.id}>
                      <button
                        className="surah"
                        onClick={() => playMP3Surah(sr.id)}
                      >
                        <b>{sr.id}</b>
                        <div>
                          <h3>{sr.name}</h3>
                          <small>
                            {sr.type === "meccan" ? "مكية" : "مدنية"} •{" "}
                            {sr.verses.length} آية
                          </small>
                        </div>
                        <Play size={18} />
                      </button>
                      <div className="tools" style={{ gap: 6, flexWrap: "wrap" }}>
                        {playlists.length > 0 && (
                          <button
                            className="chipBtn"
                            title="إضافة إلى أول قائمة تشغيل"
                            onClick={() =>
                              addSurahToPlaylist(playlists[0].id, sr)
                            }
                          >
                            <Plus size={14} /> {playlists[0].name}
                          </button>
                        )}
                        {(() => {
                          const url = AudioService.buildSurahUrl(activeMoshaf.server, sr.id);
                          const isSaved = cachedUrls.has(url);
                          const isBusy = downloadingUrl === url;
                          return (
                            <button
                              className={`chipBtn ${isSaved ? "activeIcon" : ""}`}
                              title={isSaved ? "محفوظة دون إنترنت (اضغط للحذف)" : "تنزيل للاستماع دون إنترنت"}
                              disabled={isBusy}
                              onClick={() => toggleOfflineSurah(sr)}
                            >
                              {isBusy ? (
                                <Loader2 size={13} className="spin" />
                              ) : isSaved ? (
                                <Check size={13} />
                              ) : (
                                <Download size={13} />
                              )}
                              {isSaved ? "محفوظة" : "أوفلاين"}
                            </button>
                          );
                        })()}
                      </div>
                    </div>
                  ))}
              </div>
              {cachedUrls.size > 0 && (
                <small className="muted">
                  السور المحفوظة للاستماع دون إنترنت: {cachedUrls.size}
                </small>
              )}
            </>
          )}
        </div>
      )}

      {tab === "ayah" && (
        <div className="stack">
          <div className="panel stack">
            <h3>
              <Moon size={16} style={{ display: "inline", verticalAlign: "-3px" }} />{" "}
              تكرار نطاق آيات للحفظ
            </h3>
            <div className="tools" style={{ flexWrap: "wrap" }}>
              <select
                value={rangeSurahId}
                onChange={(e) => {
                  const id = Number(e.target.value);
                  const sr = q.find((x) => x.id === id);
                  setRangeSurahId(id);
                  setRangeFrom(1);
                  setRangeTo(Math.min(7, sr?.verses.length || 7));
                }}
              >
                {q.map((sr) => (
                  <option key={sr.id} value={sr.id}>
                    {sr.id}. {sr.name}
                  </option>
                ))}
              </select>
              <input
                type="number"
                min={1}
                max={q.find((x) => x.id === rangeSurahId)?.verses.length || 286}
                value={rangeFrom}
                onChange={(e) => setRangeFrom(Number(e.target.value) || 1)}
                style={{ width: 90 }}
                aria-label="من الآية"
                placeholder="من"
              />
              <input
                type="number"
                min={rangeFrom}
                max={q.find((x) => x.id === rangeSurahId)?.verses.length || 286}
                value={rangeTo}
                onChange={(e) => setRangeTo(Number(e.target.value) || rangeFrom)}
                style={{ width: 90 }}
                aria-label="إلى الآية"
                placeholder="إلى"
              />
              <select
                value={rangeRepeat}
                onChange={(e) => setRangeRepeat(Number(e.target.value))}
                aria-label="عدد التكرارات"
              >
                <option value={1}>مرة واحدة</option>
                <option value={3}>3 مرات</option>
                <option value={5}>5 مرات</option>
                <option value={7}>7 مرات</option>
                <option value={10}>10 مرات</option>
                <option value={0}>تكرار مستمر ∞</option>
              </select>
              <button className="primary" onClick={playAyahRange}>
                <Play size={16} /> تشغيل النطاق
              </button>
            </div>
          </div>

          <div className="panel stack">
            <label>
              <small>اختر القارئ (حفص عن عاصم)</small>
              <select
                value={ayahReciterId}
                onChange={(e) => {
                  setAyahReciterId(e.target.value);
                  DatabaseService.put("user_preferences", {
                    ...s.user_preferences,
                    voice: e.target.value,
                  });
                }}
              >
                {AYAH_RECITERS.map((r) => (
                  <option key={r.id} value={r.id}>
                    {r.name} — {r.riwayah}
                  </option>
                ))}
              </select>
            </label>
            <input
              type="search"
              placeholder="ابحث باسم السورة…"
              value={surahQuery}
              onChange={(e) => setSurahQuery(e.target.value)}
            />
          </div>
          <div className="gridList">
            {filteredSurahs.map((sr) => (
              <button
                className="panel surah"
                key={sr.id}
                onClick={() => playSurahAyahs(sr)}
              >
                <b>{sr.id}</b>
                <div>
                  <h3>{sr.name}</h3>
                  <small>{sr.verses.length} آية (تشغيل متتابع)</small>
                </div>
                <Play size={18} />
              </button>
            ))}
          </div>
        </div>
      )}

      {tab === "radio" && (
        <div className="stack">
          <div className="panel stack">
            <h3>إذاعات القرآن الكريم المباشرة</h3>
            <small className="muted">بث متواصل على مدار الساعة</small>
          </div>
          <div className="gridList">
            {[
              {
                title: "تلاوات متواصلة على مدار الساعة",
                desc: "بث مباشر لمجموعة من كبار القراء",
                url: "https://backup.qurango.net/radio/tarateel",
              },
              {
                title: "تلاوات خاشعة",
                desc: "مختارات هادئة على مدار اليوم",
                url: "https://backup.qurango.net/radio/salma",
              },
              {
                title: "مختصر التفسير",
                desc: "شرح ميسّر لآيات القرآن الكريم",
                url: "https://backup.qurango.net/radio/mukhtasartafsir",
              },
              {
                title: "أذكار الصباح والمساء",
                desc: "أذكار وأدعية متواصلة",
                url: "https://backup.qurango.net/radio/athkar_sabah",
              },
              {
                title: "الرقية الشرعية",
                desc: "آيات وأدعية السكينة والشفاء",
                url: "https://backup.qurango.net/radio/roqiah",
              },
              {
                title: "الشيخ عبد الباسط عبد الصمد",
                desc: "تلاوات متواصلة مجودة ومرتلة",
                url: "https://backup.qurango.net/radio/abdulbasit_abdulsamad_mojawwad",
              },
              {
                title: "الشيخ محمود خليل الحصري",
                desc: "تلاوات مرتلة على مدار الساعة",
                url: "https://backup.qurango.net/radio/mahmoud_khalil_alhussary",
              },
              {
                title: "الشيخ محمد صديق المنشاوي",
                desc: "تلاوات خاشعة متواصلة",
                url: "https://backup.qurango.net/radio/mohammed_siddiq_alminshawi",
              },
            ].map((st) => (
              <button
                className="panel surah"
                key={st.url}
                onClick={() =>
                  AudioService.playTrack({
                    url: st.url,
                    title: st.title,
                    subtitle: "بث مباشر • " + st.desc,
                    mode: "surah",
                    surahId: 0,
                    reciterId: "radio",
                  })
                }
              >
                <b>
                  <Radio size={18} />
                </b>
                <div>
                  <h3>{st.title}</h3>
                  <small>{st.desc}</small>
                </div>
                <Play size={18} />
              </button>
            ))}
          </div>
        </div>
      )}

      {tab === "playlists" && (
        <div className="stack">
          <div className="panel stack">
            <h3>إنشاء قائمة تشغيل جديدة</h3>
            <div className="tools">
              <input
                placeholder="مثال: سور الصباح، السور القصيرة…"
                value={newPlaylistName}
                onChange={(e) => setNewPlaylistName(e.target.value)}
                onKeyDown={(e) => e.key === "Enter" && createPlaylist()}
              />
              <button className="primary" onClick={createPlaylist}>
                <Plus size={17} /> إنشاء
              </button>
            </div>
          </div>
          {!playlists.length ? (
            <div className="panel centered">
              <p>لم تنشئ أي قائمة تشغيل بعد. أنشئ قائمة ثم أضف إليها السور من تبويب القراء.</p>
            </div>
          ) : (
            playlists.map((pl) => (
              <div className="panel stack" key={pl.id}>
                <div className="between">
                  <div>
                    <h3>{pl.name}</h3>
                    <small>{pl.items.length} سورة</small>
                  </div>
                  <div className="tools">
                    <button
                      className="primary"
                      onClick={() => playPlaylist(pl)}
                    >
                      <Play size={16} /> تشغيل
                    </button>
                    <button
                      className="icon"
                      title="حذف القائمة"
                      onClick={() => removePlaylist(pl.id)}
                    >
                      <Trash2 size={16} />
                    </button>
                  </div>
                </div>
                {pl.items.length > 0 && (
                  <div className="tools">
                    {pl.items.map((it) => (
                      <span className="tag" key={it.surahId}>
                        {it.name}
                      </span>
                    ))}
                  </div>
                )}
              </div>
            ))
          )}
        </div>
      )}

    </div>
  );
}
