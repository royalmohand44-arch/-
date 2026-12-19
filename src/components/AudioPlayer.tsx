import { useEffect, useMemo, useState } from "react";
import {
  Headphones,
  ListMusic,
  Pause,
  Play,
  Plus,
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
            <small>{a.error || a.track.subtitle}</small>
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
  const [tab, setTab] = useState<"mp3" | "ayah" | "playlists">("mp3");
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
          <Headphones size={17} /> قراء MP3Quran (السور كاملة)
        </button>
        <button
          className={tab === "ayah" ? "primary" : ""}
          onClick={() => setTab("ayah")}
        >
          <Play size={17} /> تلاوة آية بآية (AlQuran Cloud)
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
            {loading && <small>جارٍ تحميل قائمة القراء من MP3Quran API…</small>}
            {loadErr && (
              <div className="noticeBox">
                تعذر الوصول إلى MP3Quran API حالياً (قد يكون بسبب انقطاع الاتصال). يمكنك
                استخدام تبويب «تلاوة آية بآية» مباشرة أو إعادة المحاولة.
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
                    </div>
                  ))}
              </div>
            </>
          )}
        </div>
      )}

      {tab === "ayah" && (
        <div className="stack">
          <div className="panel stack">
            <label>
              <small>اختر القارئ (حفص عن عاصم • CDN Islamic Network)</small>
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

      <small>
        المصادر الصوتية: MP3Quran API v3/v4 (mp3quran.net) وAlQuran Cloud / CDN Islamic Network.
        تُشغَّل التلاوات مباشرة عند توفر اتصال بالإنترنت.
      </small>
    </div>
  );
}
