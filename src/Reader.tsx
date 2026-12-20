import { Fragment, useEffect, useRef, useState } from "react";
import {
  Bookmark,
  BookOpen,
  ChevronLeft,
  ChevronRight,
  Eye,
  EyeOff,
  Heart,
  ImageDown,
  Minus,
  Play,
  Plus,
  Share2,
  Star,
} from "lucide-react";
import {
  editions,
  go,
  norm,
  put,
  toast,
  useStore,
  type Surah,
  type Verse,
} from "./data";
import {
  AudioService,
  AYAH_RECITERS,
  TafsirService,
  useAudioState,
  type TafsirResult,
} from "./services";
import { shareTextAsCard } from "./utils/shareCard";

export function Status({ error }: { error?: boolean }) {
  return (
    <div className="panel centered" role="status">
      {error ? (
        <>
          <p>تعذر تحميل البيانات. تحقق من اتصالك.</p>
          <button className="primary" onClick={() => location.reload()}>
            إعادة المحاولة
          </button>
        </>
      ) : (
        "جارٍ التحميل…"
      )}
    </div>
  );
}

export function Save({
  id,
  label,
  text,
  table = "bookmarks",
}: {
  id: string;
  label: string;
  text: string;
  table?: string;
}) {
  const s = useStore(),
    all = s[table] || {},
    active = !!all[id],
    Icon = table === "bookmarks" ? Bookmark : Heart;
  return (
    <button
      className="icon"
      title={active ? "إزالة من المحفوظات" : "حفظ في المحفوظات"}
      aria-pressed={active}
      onClick={() => {
        const list = { ...all };
        if (active) delete list[id];
        else list[id] = { label, text };
        put(table, list);
        toast(active ? "تمت الإزالة" : "تم الحفظ");
      }}
    >
      <Icon size={19} fill={active ? "currentColor" : "none"} />
    </button>
  );
}

export function Share({ text }: { text: string }) {
  return (
    <button
      className="icon"
      title="مشاركة"
      onClick={async () => {
        try {
          if (navigator.share) await navigator.share({ text });
          else {
            await navigator.clipboard.writeText(text);
            toast("تم نسخ النص");
          }
        } catch (e: any) {
          if (e.name !== "AbortError") window.prompt("انسخ النص", text);
        }
      }}
    >
      <Share2 size={18} />
    </button>
  );
}

export function Index({
  q,
  verses,
  tafsir = false,
}: {
  q: Surah[];
  verses: Verse[];
  tafsir?: boolean;
}) {
  const [term, search] = useState(""),
    [tab, setTab] = useState<"surahs" | "juz">("surahs"),
    [favOnly, setFavOnly] = useState(false),
    s = useStore(),
    favSurahs: Record<string, boolean> = s.favorite_surahs || {},
    word = norm(term),
    last = verses[s.reading_progress - 1],
    found = word ? verses.filter((v) => norm(v.text).includes(word)) : [],
    list = q.filter((v) => {
      if (favOnly && !favSurahs[v.id]) return false;
      return !word || norm(v.name).includes(word) || String(v.id) === word;
    }),
    [limit, more] = useState(24);

  function toggleFavSurah(e: React.MouseEvent, id: number) {
    e.stopPropagation();
    const next = { ...favSurahs };
    if (next[id]) delete next[id];
    else next[id] = true;
    put("favorite_surahs", next);
    toast(next[id] ? "أضيفت السورة للمفضلة" : "أزيلت السورة من المفضلة");
  }

  return (
    <div className="stack">
      <div className="tools">
        <button
          className={tab === "surahs" && !favOnly ? "primary" : ""}
          onClick={() => {
            setTab("surahs");
            setFavOnly(false);
          }}
        >
          السور (114)
        </button>
        <button
          className={tab === "juz" ? "primary" : ""}
          onClick={() => {
            setTab("juz");
            setFavOnly(false);
          }}
        >
          الأجزاء (30)
        </button>
        <button
          className={favOnly ? "primary" : ""}
          onClick={() => {
            setTab("surahs");
            setFavOnly(!favOnly);
          }}
        >
          <Star size={16} fill={favOnly ? "currentColor" : "none"} /> المفضلة (
          {Object.keys(favSurahs).length})
        </button>
      </div>

      {last && !term && tab === "surahs" && !favOnly && (
        <button className="primary" onClick={() => go("read/" + last.num)}>
          <BookOpen size={18} /> متابعة القراءة • {last.name} : {last.id} • ص{" "}
          {last.page}
        </button>
      )}

      {tab === "surahs" && (
        <>
          <input
            type="search"
            placeholder="ابحث باسم السورة، رقمها، أو بكلمات من آية"
            value={term}
            onChange={(e) => {
              search(e.target.value);
              more(24);
            }}
          />
          <div className="gridList">
            {list.map((v) => (
              <div className="panel surahCard" key={v.id}>
                <button
                  className="surah"
                  onClick={() =>
                    go("read/" + v.verses[0].num + (tafsir ? "/explain" : ""))
                  }
                >
                  <b>{v.id}</b>
                  <div>
                    <h3>{v.name}</h3>
                    <small>
                      {v.type === "meccan" ? "مكية" : "مدنية"} •{" "}
                      {v.verses.length} آية
                    </small>
                  </div>
                  <small>ص {v.verses[0].page}</small>
                </button>
                <button
                  className="icon sm favCorner"
                  title={
                    favSurahs[v.id] ? "إزالة من المفضلة" : "إضافة للمفضلة"
                  }
                  onClick={(e) => toggleFavSurah(e, v.id)}
                >
                  <Star
                    size={16}
                    fill={favSurahs[v.id] ? "currentColor" : "none"}
                  />
                </button>
              </div>
            ))}
          </div>
          {found.slice(0, limit).map((v) => (
            <button
              className="panel"
              key={v.num}
              onClick={() => go("read/" + v.num + (tafsir ? "/explain" : ""))}
            >
              <strong>
                {v.name} : {v.id}
              </strong>{" "}
              <small>ص {v.page}</small>
              <p className="naskh">{v.text}</p>
            </button>
          ))}
          {found.length > limit && (
            <button className="primary" onClick={() => more(limit + 24)}>
              عرض المزيد ({found.length - limit})
            </button>
          )}
          {!list.length && !found.length && (
            <p className="panel centered">لا توجد نتائج مطابقة</p>
          )}
        </>
      )}

      {tab === "juz" && (
        <div className="gridList">
          {Array.from({ length: 30 }, (_, i) => {
            const juz = i + 1;
            const firstV = verses.find((v) => v.juz === juz);
            if (!firstV) return null;
            return (
              <button
                className="panel surah"
                key={juz}
                onClick={() =>
                  go("read/" + firstV.num + (tafsir ? "/explain" : ""))
                }
              >
                <b>{juz}</b>
                <div>
                  <h3>الجزء {juz}</h3>
                  <small>
                    يبدأ من سورة {firstV.name} : {firstV.id}
                  </small>
                </div>
                <small>ص {firstV.page}</small>
              </button>
            );
          })}
        </div>
      )}
    </div>
  );
}

function Explain({ v, edition }: { v: Verse; edition: string }) {
  const [res, setRes] = useState<{
    key: string;
    data?: TafsirResult;
    error?: boolean;
  }>({ key: "" });
  const key = `${v.num}:${edition}`;

  useEffect(() => {
    let live = true;
    TafsirService.fetchAyah(v, edition).then(
      (data) => live && setRes({ key, data }),
      () => live && setRes({ key, error: true }),
    );
    return () => {
      live = false;
    };
  }, [v, edition, key]);

  if (res.key !== key) return <Status />;
  if (res.error || !res.data) return <Status error />;

  return (
    <div className="explain panel">
      <div className="between">
        <strong>
          {v.name} : {v.id}
        </strong>
        <Share text={`${v.text}\n\n${res.data.text}`} />
      </div>
      <p dir={res.data.dir}>{res.data.text}</p>
    </div>
  );
}

export function Reader({
  q,
  verses,
  n,
  explain,
}: {
  q: Surah[];
  verses: Verse[];
  n: number;
  explain: string;
}) {
  const v = verses[n - 1] || verses[0],
    s = useStore(),
    prefs = s.user_preferences || {},
    size = prefs.size || 29,
    paperMode: "ivory" | "sepia" | "night" = prefs.paper || "ivory",
    [hideUI, setHideUI] = useState(false),
    [flipDir, setFlipDir] = useState<"next" | "prev" | "">(""),
    [edition, change] = useState(
      explain ? prefs.defaultTafsir || "ar.muyassar" : "",
    ),
    audioState = useAudioState(),
    start = useRef(0),
    prevPageRef = useRef(v.page),
    voice = prefs.voice || AYAH_RECITERS[0].id,
    label = "سورة " + v.name + " • الآية " + v.id,
    id = "read/" + v.num,
    pageVerses = verses.filter((x) => x.page === v.page);

  function select(num: number) {
    if (verses[num - 1]) {
      history.replaceState(history.state, "", "#read/" + num);
      window.dispatchEvent(new Event("hashchange"));
    }
  }

  function goPage(p: number) {
    const a = verses.find((x) => x.page === p);
    if (a) select(a.num);
  }

  useEffect(() => {
    if (v.page !== prevPageRef.current) {
      setFlipDir(v.page > prevPageRef.current ? "next" : "prev");
      prevPageRef.current = v.page;
      const t = setTimeout(() => setFlipDir(""), 360);
      return () => clearTimeout(t);
    }
  }, [v.page]);

  useEffect(() => {
    put("reading_progress", v.num);
    const el = document.getElementById("v" + v.num);
    if (
      el &&
      (el.getBoundingClientRect().top > innerHeight - 130 ||
        el.getBoundingClientRect().top < 80)
    ) {
      el.scrollIntoView?.({ block: "center" });
    }
  }, [v]);

  useEffect(() => {
    if (
      audioState.playing &&
      audioState.track?.mode === "ayah" &&
      audioState.track.ayahNum &&
      audioState.track.ayahNum !== v.num
    ) {
      select(audioState.track.ayahNum);
    }
  }, [audioState.playing, audioState.track?.mode, audioState.track?.ayahNum]);

  useEffect(() => {
    const esc = (e: KeyboardEvent) => {
      if (e.key === "Escape") setHideUI(false);
    };
    window.addEventListener("keydown", esc);
    return () => window.removeEventListener("keydown", esc);
  }, []);

  function playFromCurrentAyah() {
    const rec =
      AYAH_RECITERS.find((r) => r.id === voice) || AYAH_RECITERS[0];
    const surahVerses = q[v.surah - 1].verses;
    const queue = surahVerses.map((x) => ({
      url: AudioService.buildAyahUrl(rec.id, x.num),
      title: `سورة ${v.name} • آية ${x.id}`,
      subtitle: `${rec.name} • ${rec.riwayah}`,
      mode: "ayah" as const,
      surahId: v.surah,
      ayahNum: x.num,
      reciterId: rec.id,
    }));
    AudioService.playTrack(queue[v.id - 1], queue, v.id - 1);
  }

  return (
    <section
      className={`panel reader stack paper-${paperMode} ${hideUI ? "immersive" : ""}`}
    >
      {!hideUI && (
        <div className="between" style={{ flexWrap: "wrap", gap: 8 }}>
          <div className="tools">
            <button title="فهرس السور" onClick={() => go("quran")}>
              الفهرس
            </button>
            <select
              aria-label="السورة"
              value={v.surah}
              onChange={(e) => select(q[+e.target.value - 1].verses[0].num)}
            >
              {q.map((x) => (
                <option key={x.id} value={x.id}>
                  {x.id}. {x.name}
                </option>
              ))}
            </select>
          </div>
          <div className="tools">
            <button
              title="تصغير الخط"
              disabled={size <= 19}
              onClick={() =>
                put("user_preferences", { ...prefs, size: size - 2 })
              }
            >
              <Minus size={16} />
            </button>
            <button
              title="تكبير الخط"
              disabled={size >= 48}
              onClick={() =>
                put("user_preferences", { ...prefs, size: size + 2 })
              }
            >
              <Plus size={16} />
            </button>
            <button
              title="وضع القراءة الهادئة"
              onClick={() => setHideUI(true)}
            >
              <EyeOff size={16} />
            </button>
          </div>
        </div>
      )}

      {hideUI && (
        <div className="immersiveBar">
          <button
            className="primary"
            onClick={() => setHideUI(false)}
            title="إظهار الأدوات"
          >
            <Eye size={16} /> إظهار الأدوات
          </button>
        </div>
      )}

      <div
        className={`mushafFrame ${flipDir ? "flip-" + flipDir : ""}`}
        onTouchStart={(e) => (start.current = e.touches[0].clientX)}
        onTouchEnd={(e) => {
          const dx = e.changedTouches[0].clientX - start.current;
          if (Math.abs(dx) > 75) goPage(v.page + (dx > 0 ? 1 : -1));
        }}
        onDoubleClick={() => setHideUI(!hideUI)}
      >
        <div className="mushafHeader">
          <span>الجزء {v.juz.toLocaleString("ar-EG")}</span>
          <span>سورة {v.name}</span>
        </div>

        <div
          className="mushaf"
          style={{
            fontSize: size,
            fontFamily:
              prefs.quranFont === "naskh"
                ? "'Noto Naskh Arabic', Amiri, serif"
                : "Amiri, 'Noto Naskh Arabic', serif",
          }}
        >
          {pageVerses.map((x) => (
            <Fragment key={x.num}>
              {x.id === 1 && (
                <>
                  <h2>سورة {x.name}</h2>
                  {![1, 9].includes(x.surah) && (
                    <div className="bismillah">{verses[0].text}</div>
                  )}
                </>
              )}
              <span
                role="button"
                tabIndex={0}
                onKeyDown={(e) => {
                  if (e.key === "Enter" || e.key === " ") {
                    e.preventDefault();
                    select(x.num);
                  }
                }}
                id={"v" + x.num}
                onClick={() => select(x.num)}
                className={v === x ? "chosen" : ""}
              >
                {x.text} <span>﴿{x.id.toLocaleString("ar-EG")}﴾</span>
              </span>{" "}
            </Fragment>
          ))}
        </div>

        <div className="mushafFooter">
          <span>{v.page.toLocaleString("ar-EG")}</span>
        </div>
      </div>

      {!hideUI && (
        <>
          <div className="between">
            <button disabled={v.page === 1} onClick={() => goPage(v.page - 1)}>
              <ChevronRight />
              السابقة
            </button>
            <select
              aria-label="الصفحة"
              value={v.page}
              onChange={(e) => goPage(+e.target.value)}
            >
              {Array.from({ length: 604 }, (_, i) => (
                <option key={i} value={i + 1}>
                  صفحة {i + 1}
                </option>
              ))}
            </select>
            <button
              disabled={v.page === 604}
              onClick={() => goPage(v.page + 1)}
            >
              التالية
              <ChevronLeft />
            </button>
          </div>

          <div className="tools" style={{ justifyContent: "space-between" }}>
            <div className="tools">
              <button
                className="primary"
                title="استماع للآية"
                onClick={playFromCurrentAyah}
              >
                <Play size={16} /> استماع
              </button>
              <Save {...{ id, label, text: v.text }} />
              <Share text={v.text + " — " + label} />
              <button
                className="icon"
                title="حفظ الآية كصورة"
                onClick={() =>
                  shareTextAsCard(
                    v.text,
                    label,
                    "﴿ آيَةٌ مِنَ الْقُرْآنِ الْكَرِيمِ ﴾",
                    "taaa-verse",
                  )
                }
              >
                <ImageDown size={18} />
              </button>
            </div>
            <select
              aria-label="التفسير"
              value={edition}
              onChange={(e) => change(e.target.value)}
            >
              <option value="">التفسير</option>
              {Object.entries(editions).map(([k, t]) => (
                <option value={k} key={k}>
                  {t}
                </option>
              ))}
            </select>
          </div>
        </>
      )}

      {edition && <Explain v={v} edition={edition} />}
    </section>
  );
}
