import { Fragment, useEffect, useMemo, useRef, useState } from "react";
import {
  Bookmark,
  BookOpen,
  ChevronLeft,
  ChevronRight,
  Heart,
  ImageDown,
  List,
  Minus,
  Play,
  Plus,
  Share2,
  Star,
  X,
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
      onClick={(e) => {
        e.stopPropagation();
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
      onClick={async (e) => {
        e.stopPropagation();
        try {
          if (navigator.share) await navigator.share({ text });
          else {
            await navigator.clipboard.writeText(text);
            toast("تم نسخ النص");
          }
        } catch (err: any) {
          if (err.name !== "AbortError") window.prompt("انسخ النص", text);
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

function Explain({
  v,
  edition,
  onClose,
}: {
  v: Verse;
  edition: string;
  onClose: () => void;
}) {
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

  return (
    <div
      className="tafsirDrawer panel stack"
      onClick={(e) => e.stopPropagation()}
    >
      <div className="between">
        <strong>
          تفسير {v.name} : {v.id}
        </strong>
        <button className="icon" title="إغلاق" onClick={onClose}>
          <X size={17} />
        </button>
      </div>
      {res.key !== key ? (
        <small>جارٍ التحميل…</small>
      ) : res.error || !res.data ? (
        <small>تعذر تحميل التفسير حالياً.</small>
      ) : (
        <p dir={res.data.dir} style={{ margin: 0, lineHeight: 1.9 }}>
          {res.data.text}
        </p>
      )}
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
  const initialVerse = verses[n - 1] || verses[0],
    s = useStore(),
    prefs = s.user_preferences || {},
    paperMode: "ivory" | "sepia" | "night" = prefs.paper || "ivory",
    userZoomOffset = Number(prefs.readerZoomOffset || 0),
    [pageNum, setPageNum] = useState(initialVerse.page),
    // Start PURE & CLEAN: zero highlight, zero tools on page load
    [selectedNum, setSelectedNum] = useState<number | null>(
      explain ? initialVerse.num : null,
    ),
    [flipDir, setFlipDir] = useState<"next" | "prev" | "">(""),
    [edition, change] = useState(
      explain ? prefs.defaultTafsir || "ar.muyassar" : "",
    ),
    audioState = useAudioState(),
    startX = useRef(0),
    startY = useRef(0),
    prevPageRef = useRef(initialVerse.page),
    voice = prefs.voice || AYAH_RECITERS[0].id,
    pageVerses = useMemo(
      () => verses.filter((x) => x.page === pageNum),
      [verses, pageNum],
    ),
    activeSurahFirst = pageVerses[0] || initialVerse,
    selectedVerse = selectedNum ? verses[selectedNum - 1] || null : null,
    label = selectedVerse
      ? "سورة " + selectedVerse.name + " • الآية " + selectedVerse.id
      : "",
    id = selectedVerse ? "read/" + selectedVerse.num : "";

  // Auto-fit font size so the ENTIRE Mushaf page fits inside 100dvh with ZERO scroll!
  const autoFontSize = useMemo(() => {
    const chars = pageVerses.reduce((sum, x) => sum + x.text.length + 5, 0);
    const hasHeading = pageVerses.some((x) => x.id === 1);
    const effective = chars + (hasHeading ? 120 : 0);
    // Tuned for mobile & desktop: fewer chars (e.g. Fatiha/short pages) = larger graceful calligraphy
    let base = 22;
    if (effective < 180) base = 30;
    else if (effective < 320) base = 26;
    else if (effective < 480) base = 23;
    else if (effective < 650) base = 21;
    else if (effective < 820) base = 19.5;
    else base = 18;
    return Math.max(15, Math.min(34, base + userZoomOffset));
  }, [pageVerses, userZoomOffset]);

  useEffect(() => {
    setPageNum(initialVerse.page);
    setSelectedNum(explain ? initialVerse.num : null);
    if (!explain) change("");
  }, [initialVerse.page, explain]);

  function clearSelection() {
    setSelectedNum(null);
    change("");
  }

  function goPage(p: number) {
    if (p < 1 || p > 604) return;
    const first = verses.find((x) => x.page === p);
    if (!first) return;
    if (prefs.vibrate !== false && typeof navigator !== "undefined") {
      navigator.vibrate?.(10);
    }
    setPageNum(p);
    clearSelection();
    history.replaceState(history.state, "", "#read/" + first.num);
    window.dispatchEvent(new Event("hashchange"));
  }

  useEffect(() => {
    if (pageNum !== prevPageRef.current) {
      setFlipDir(pageNum > prevPageRef.current ? "next" : "prev");
      prevPageRef.current = pageNum;
      const t = setTimeout(() => setFlipDir(""), 320);
      return () => clearTimeout(t);
    }
  }, [pageNum]);

  useEffect(() => {
    if (activeSurahFirst) {
      put("reading_progress", selectedVerse?.num || activeSurahFirst.num);
    }
  }, [pageNum, selectedVerse?.num]);

  useEffect(() => {
    if (
      audioState.playing &&
      audioState.track?.mode === "ayah" &&
      audioState.track.ayahNum
    ) {
      const av = verses[audioState.track.ayahNum - 1];
      if (av) {
        setPageNum(av.page);
        setSelectedNum(av.num);
      }
    }
  }, [audioState.playing, audioState.track?.mode, audioState.track?.ayahNum]);

  useEffect(() => {
    const esc = (e: KeyboardEvent) => {
      if (e.key === "Escape") clearSelection();
    };
    const dismiss = (e: Event) => {
      if (selectedNum !== null || edition) {
        e.preventDefault();
        clearSelection();
      }
    };
    window.addEventListener("keydown", esc);
    window.addEventListener("dismiss-overlay", dismiss);
    return () => {
      window.removeEventListener("keydown", esc);
      window.removeEventListener("dismiss-overlay", dismiss);
    };
  }, [selectedNum, edition]);

  function playFromAyah(target: Verse) {
    const rec =
      AYAH_RECITERS.find((r) => r.id === voice) || AYAH_RECITERS[0];
    const surahVerses = q[target.surah - 1].verses;
    const queue = surahVerses.map((x) => ({
      url: AudioService.buildAyahUrl(rec.id, x.num),
      title: `سورة ${target.name} • آية ${x.id}`,
      subtitle: `${rec.name} • ${rec.riwayah}`,
      mode: "ayah" as const,
      surahId: target.surah,
      ayahNum: x.num,
      reciterId: rec.id,
    }));
    AudioService.playTrack(queue[target.id - 1], queue, target.id - 1);
  }

  const mushafFontFamily =
    prefs.quranFont === "naskh"
      ? "'Noto Naskh Arabic', 'KFGQPC Hafs', Amiri, serif"
      : prefs.quranFont === "amiri"
        ? "Amiri, 'KFGQPC Hafs', serif"
        : "'KFGQPC Hafs', Amiri, 'Noto Naskh Arabic', serif";

  return (
    <section
      className={`mushafFullscreen paper-${paperMode}`}
      onClick={clearSelection}
      onTouchStart={(e) => {
        startX.current = e.touches[0].clientX;
        startY.current = e.touches[0].clientY;
      }}
      onTouchEnd={(e) => {
        const dx = e.changedTouches[0].clientX - startX.current;
        const dy = e.changedTouches[0].clientY - startY.current;
        if (Math.abs(dx) > 65 && Math.abs(dx) > Math.abs(dy)) {
          // RTL: swipe right -> next page; swipe left -> previous page
          goPage(pageNum + (dx > 0 ? 1 : -1));
        }
      }}
    >
      <div className={`mushafPageInner ${flipDir ? "flip-" + flipDir : ""}`}>
        <div className="mushafPageMeta">
          <span>الجزء {activeSurahFirst.juz.toLocaleString("ar-EG")}</span>
          <span>سورة {activeSurahFirst.name}</span>
        </div>

        <div
          className="mushafPageBody"
          style={{
            fontSize: autoFontSize,
            fontFamily: mushafFontFamily,
          }}
        >
          {pageVerses.map((x) => (
            <Fragment key={x.num}>
              {x.id === 1 && (
                <>
                  <h2 className="mushafSurahBanner">سورة {x.name}</h2>
                  {![1, 9].includes(x.surah) && (
                    <div className="mushafBismillah">{verses[0].text}</div>
                  )}
                </>
              )}
              <span
                role="button"
                tabIndex={0}
                onKeyDown={(e) => {
                  if (e.key === "Enter" || e.key === " ") {
                    e.preventDefault();
                    e.stopPropagation();
                    setSelectedNum((prev) => (prev === x.num ? null : x.num));
                  }
                }}
                id={"v" + x.num}
                onClick={(e) => {
                  e.stopPropagation();
                  setSelectedNum((prev) => {
                    if (prev === x.num) {
                      change("");
                      return null;
                    }
                    return x.num;
                  });
                }}
                className={selectedNum === x.num ? "chosen" : ""}
              >
                {x.text}{" "}
                <span className="ayahEndMark">
                  ﴿{x.id.toLocaleString("ar-EG")}﴾
                </span>
              </span>{" "}
            </Fragment>
          ))}
        </div>

        <div className="mushafPageFoot">
          <button
            className="pageEdgeBtn"
            aria-label="الصفحة السابقة"
            disabled={pageNum === 1}
            onClick={(e) => {
              e.stopPropagation();
              goPage(pageNum - 1);
            }}
          >
            <ChevronRight size={16} />
          </button>
          <span>{pageNum.toLocaleString("ar-EG")}</span>
          <button
            className="pageEdgeBtn"
            aria-label="الصفحة التالية"
            disabled={pageNum === 604}
            onClick={(e) => {
              e.stopPropagation();
              goPage(pageNum + 1);
            }}
          >
            <ChevronLeft size={16} />
          </button>
        </div>
      </div>

      {selectedVerse && edition && (
        <Explain
          v={selectedVerse}
          edition={edition}
          onClose={() => change("")}
        />
      )}

      {selectedVerse && (
        <div
          className="ayahSheet stack"
          role="toolbar"
          aria-label="أدوات الآية"
          onClick={(e) => e.stopPropagation()}
        >
          <div className="between">
            <strong style={{ fontSize: "0.92rem" }}>{label}</strong>
            <div className="tools" style={{ gap: 4 }}>
              <button
                className="icon"
                title="تصغير الخط"
                onClick={() =>
                  put("user_preferences", {
                    ...prefs,
                    readerZoomOffset: Math.max(-6, userZoomOffset - 1),
                  })
                }
              >
                <Minus size={16} />
              </button>
              <button
                className="icon"
                title="تكبير الخط"
                onClick={() =>
                  put("user_preferences", {
                    ...prefs,
                    readerZoomOffset: Math.min(8, userZoomOffset + 1),
                  })
                }
              >
                <Plus size={16} />
              </button>
              <button
                className="icon"
                title="الفهرس"
                onClick={() => go("quran")}
              >
                <List size={17} />
              </button>
              <button className="icon" title="إغلاق" onClick={clearSelection}>
                <X size={18} />
              </button>
            </div>
          </div>
          <div
            className="tools"
            style={{ flexWrap: "wrap", justifyContent: "space-between" }}
          >
            <div className="tools">
              <button
                className="primary"
                title="استماع للآية"
                onClick={() => playFromAyah(selectedVerse)}
              >
                <Play size={16} /> استماع
              </button>
              <Save {...{ id, label, text: selectedVerse.text }} />
              <Share text={selectedVerse.text + " — " + label} />
              <button
                className="icon"
                title="حفظ الآية كصورة"
                onClick={() =>
                  shareTextAsCard(
                    selectedVerse.text,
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
        </div>
      )}
    </section>
  );
}
