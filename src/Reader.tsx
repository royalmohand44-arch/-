import { Fragment, useEffect, useRef, useState } from "react";
import {
  Bookmark,
  BookOpen,
  ChevronLeft,
  ChevronRight,
  Eye,
  EyeOff,
  Headphones,
  Heart,
  ImageDown,
  Maximize,
  Minimize,
  Minus,
  NotebookPen,
  Play,
  Plus,
  Share2,
  Star,
  Sparkles,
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
  DatabaseService,
  QURAN_TOPICS,
  QuranService,
  TafsirService,
  useAudioState,
  type AyahEnrichment,
  type PersonalNote,
  type TafsirResult,
  type WordMeaning,
} from "./services";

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
    [tab, setTab] = useState<"surahs" | "juz" | "topics">(
      tafsir ? "topics" : "surahs",
    ),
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
          className={tab === "surahs" ? "primary" : ""}
          onClick={() => setTab("surahs")}
        >
          السور (114)
        </button>
        <button
          className={tab === "juz" ? "primary" : ""}
          onClick={() => setTab("juz")}
        >
          الأجزاء (30)
        </button>
        <button
          className={tab === "topics" ? "primary" : ""}
          onClick={() => setTab("topics")}
        >
          <Sparkles size={16} /> الموضوعات القرآنية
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
        <button onClick={() => go("audio")}>
          <Headphones size={16} /> التلاوات
        </button>
      </div>

      {last && !term && tab === "surahs" && (
        <button className="primary" onClick={() => go("read/" + last.num)}>
          <BookOpen size={18} /> متابعة القراءة • {last.name} : {last.id} • صفحة{" "}
          {last.page} • الجزء {last.juz}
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

      {tab === "topics" && (
        <div className="stack">
          <small>
            فهرس موضوعي مستند مباشرة إلى آيات المصحف المحلي. اضغط أي آية لفتحها
            مع التفسير ومعاني الكلمات.
          </small>
          <div className="gridList">
            {QURAN_TOPICS.map((topic) => (
              <article className="panel stack" key={topic.id}>
                <div>
                  <h3>{topic.title}</h3>
                  <small>{topic.description}</small>
                </div>
                <div className="stack topicRefs">
                  {topic.refs.map(([sId, aId]) => {
                    const v = q[sId - 1]?.verses[aId - 1];
                    if (!v) return null;
                    return (
                      <button
                        className="topicVerseBtn"
                        key={`${sId}:${aId}`}
                        onClick={() => go(`read/${v.num}/explain`)}
                      >
                        <small>
                          {v.name} : {v.id}
                        </small>
                        <p className="naskh line-clamp-2">{v.text}</p>
                      </button>
                    );
                  })}
                </div>
              </article>
            ))}
          </div>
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
        <Share
          text={`${v.text}\n\n${res.data.text}\n— ${res.data.sourceLabel}`}
        />
      </div>
      <p dir={res.data.dir}>{res.data.text}</p>
      <small>
        المصدر: {res.data.sourceLabel} • {res.data.author}
      </small>
    </div>
  );
}

function WordByWord({ v }: { v: Verse }) {
  const [words, setWords] = useState<WordMeaning[] | null | undefined>(
    undefined,
  );
  useEffect(() => {
    let live = true;
    setWords(undefined);
    QuranService.fetchWordMeanings(v.surah, v.id).then(
      (w) => live && setWords(w),
    );
    return () => {
      live = false;
    };
  }, [v.surah, v.id]);

  if (words === undefined) return <small>جارٍ جلب معاني الكلمات…</small>;
  if (!words?.length)
    return (
      <small>
        معاني الكلمات غير متاحة حالياً. تأكد من الاتصال بالإنترنت وأعد المحاولة.
      </small>
    );

  return (
    <div className="panel stack">
      <strong>
        كلمات الآية ({v.name} : {v.id})
      </strong>
      <div className="wordGrid">
        {words.map((w) => (
          <div className="wordChip" key={w.id}>
            <span className="naskh">{w.text_uthmani}</span>
            {w.translation && <small dir="ltr">{w.translation}</small>}
          </div>
        ))}
      </div>
    </div>
  );
}

async function shareVerseCard(text: string, label: string) {
  try {
    const size = 1080;
    const canvas = document.createElement("canvas");
    canvas.width = size;
    canvas.height = size;
    const ctx = canvas.getContext("2d");
    if (!ctx) throw new Error("no canvas");

    // Deep emerald gradient background
    const grad = ctx.createLinearGradient(0, 0, size, size);
    grad.addColorStop(0, "#02382e");
    grad.addColorStop(0.55, "#055c4a");
    grad.addColorStop(1, "#022c24");
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, size, size);

    // Subtle geometric border frame
    ctx.strokeStyle = "rgba(239, 200, 123, 0.55)";
    ctx.lineWidth = 4;
    ctx.strokeRect(48, 48, size - 96, size - 96);
    ctx.strokeStyle = "rgba(239, 200, 123, 0.25)";
    ctx.lineWidth = 2;
    ctx.strokeRect(64, 64, size - 128, size - 128);

    // Header badge
    ctx.textAlign = "center";
    ctx.direction = "rtl";
    ctx.fillStyle = "#efc87b";
    ctx.font = "700 28px Tajawal, Arial, sans-serif";
    ctx.fillText("﴿ آيَةٌ مِنَ الْقُرْآنِ الْكَرِيمِ ﴾", size / 2, 160);

    // Wrap Arabic verse text
    const maxWidth = size - 210;
    const fontSize = text.length > 260 ? 38 : text.length > 140 ? 46 : 56;
    const lineHeight = Math.round(fontSize * 1.9);
    ctx.font = `700 ${fontSize}px Amiri, "Noto Naskh Arabic", serif`;
    ctx.fillStyle = "#f9fbfa";

    const words = text.split(/\s+/);
    const lines: string[] = [];
    let current = "";
    for (const w of words) {
      const test = current ? `${current} ${w}` : w;
      if (ctx.measureText(test).width > maxWidth && current) {
        lines.push(current);
        current = w;
      } else {
        current = test;
      }
    }
    if (current) lines.push(current);

    const visibleLines = lines.slice(0, 9);
    const totalH = visibleLines.length * lineHeight;
    let y = Math.round(size / 2 - totalH / 2 + fontSize * 0.4);
    for (const ln of visibleLines) {
      ctx.fillText(ln, size / 2, y);
      y += lineHeight;
    }

    // Reference label
    ctx.fillStyle = "#efc87b";
    ctx.font = "700 30px Tajawal, Arial, sans-serif";
    ctx.fillText(label, size / 2, size - 190);

    // Brand footer
    ctx.fillStyle = "rgba(255,255,255,0.68)";
    ctx.font = "600 24px Tajawal, Arial, sans-serif";
    ctx.fillText("طاعة  |  MR1 TAA'A", size / 2, size - 115);

    const blob = await new Promise<Blob | null>((res) =>
      canvas.toBlob((b) => res(b), "image/png"),
    );
    if (!blob) throw new Error("blob failed");
    const file = new File([blob], "taaa-verse.png", { type: "image/png" });
    if (navigator.canShare?.({ files: [file] })) {
      await navigator.share({ files: [file], title: label, text: `${text} — ${label}` });
      return;
    }
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `taaa-${label.replace(/\s+/g, "-")}.png`;
    a.click();
    window.setTimeout(() => URL.revokeObjectURL(url), 1500);
    toast("تم حفظ بطاقة الآية كصورة PNG");
  } catch {
    toast("تعذر إنشاء بطاقة الصورة في هذا المتصفح");
  }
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
    [full, zoom] = useState(false),
    [hideUI, setHideUI] = useState(false),
    [flipDir, setFlipDir] = useState<"next" | "prev" | "">(""),
    [edition, change] = useState(
      explain ? prefs.defaultTafsir || "ar.muyassar" : "",
    ),
    [compareEdition, setCompareEdition] = useState(""),
    [showWords, setShowWords] = useState(false),
    [showNote, setShowNote] = useState(false),
    [noteDraft, setNoteDraft] = useState(""),
    [meta, setMeta] = useState<AyahEnrichment | null>(null),
    audioState = useAudioState(),
    start = useRef(0),
    prevPageRef = useRef(v.page),
    voice = prefs.voice || AYAH_RECITERS[0].id,
    label = "سورة " + v.name + " • الآية " + v.id,
    id = "read/" + v.num,
    pageVerses = verses.filter((x) => x.page === v.page),
    notesMap: Record<string, PersonalNote> = s.personal_notes || {},
    existingNote = notesMap[id];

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

  // Sync reader highlight & page when global audio player advances ayah-by-ayah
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
    let live = true;
    setMeta(null);
    QuranService.fetchAyahMetadata(v.num).then((m) => live && setMeta(m));
    return () => {
      live = false;
    };
  }, [v.num]);

  useEffect(() => {
    if (showNote) setNoteDraft(existingNote?.note || "");
  }, [showNote, id, existingNote?.note]);

  useEffect(() => {
    const esc = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        zoom(false);
        setHideUI(false);
      }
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

  function saveNote() {
    const trimmed = noteDraft.trim();
    const next = { ...notesMap };
    if (!trimmed) {
      delete next[id];
      toast("تم حذف الملاحظة");
    } else {
      next[id] = {
        id,
        targetType: "verse",
        label,
        excerpt: v.text,
        note: trimmed,
        route: id,
        updatedAt: new Date().toISOString(),
      };
      toast("تم حفظ الملاحظة");
    }
    DatabaseService.put("personal_notes", next);
    setShowNote(false);
  }

  const hizbText = QuranService.formatHizbLabel(meta?.hizbQuarter);

  return (
    <section
      className={`panel reader stack paper-${paperMode} ${full ? "full" : ""} ${hideUI ? "immersive" : ""}`}
    >
      {!hideUI && (
        <>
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
            <select
              aria-label="الآية"
              value={v.id}
              onChange={(e) => select(v.num - v.id + Number(e.target.value))}
            >
              {q[v.surah - 1].verses.map((x) => (
                <option key={x.id} value={x.id}>
                  آية {x.id}
                </option>
              ))}
            </select>
            <select
              aria-label="الجزء"
              value={v.juz}
              onChange={(e) => {
                const target = verses.find((x) => x.juz === +e.target.value);
                if (target) select(target.num);
              }}
            >
              {Array.from({ length: 30 }, (_, i) => (
                <option key={i} value={i + 1}>
                  جزء {i + 1}
                </option>
              ))}
            </select>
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
              title="تصغير الخط"
              disabled={size <= 19}
              onClick={() =>
                put("user_preferences", { ...prefs, size: size - 2 })
              }
            >
              <Minus size={16} />
            </button>
            <select
              aria-label="خلفية القراءة"
              value={paperMode}
              onChange={(e) =>
                put("user_preferences", { ...prefs, paper: e.target.value })
              }
            >
              <option value="ivory">عاجي</option>
              <option value="sepia">ورقي دافئ</option>
              <option value="night">ليلي</option>
            </select>
            <button title="ملء الشاشة" onClick={() => zoom(!full)}>
              {full ? <Minimize size={16} /> : <Maximize size={16} />}
            </button>
            <button
              title="إخفاء الأدوات أثناء القراءة"
              onClick={() => setHideUI(true)}
            >
              <EyeOff size={16} />
            </button>
          </div>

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
        </>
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
          <span>
            {hizbText && `${hizbText} • `}
            سورة {v.name}
            {meta?.sajda ? " • ۩ سجدة" : ""}
          </span>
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
        <div className="controls stack">
          <div className="tools">
            <button
              title="الآية السابقة"
              disabled={v.num === 1}
              onClick={() => select(v.num - 1)}
            >
              <ChevronRight />
            </button>
            <button
              className="primary"
              title="تشغيل التلاوة في المشغل المستمر"
              onClick={playFromCurrentAyah}
            >
              <Play size={16} /> استماع للآية
            </button>
            <button
              title="الآية التالية"
              disabled={v.num === 6236}
              onClick={() => select(v.num + 1)}
            >
              <ChevronLeft />
            </button>
            <select
              aria-label="القارئ"
              value={voice}
              onChange={(e) =>
                put("user_preferences", { ...prefs, voice: e.target.value })
              }
            >
              {AYAH_RECITERS.map((r) => (
                <option key={r.id} value={r.id}>
                  {r.name}
                </option>
              ))}
            </select>
          </div>
          <div className="tools">
            <small>{label}</small>
            <Save {...{ id, label, text: v.text }} />
            <Save {...{ id, label, text: v.text }} table="favorite_verses" />
            <button
              className={`icon ${existingNote ? "activeIcon" : ""}`}
              title="إضافة ملاحظة شخصية"
              onClick={() => setShowNote(!showNote)}
            >
              <NotebookPen size={18} />
            </button>
            <Share text={v.text + " — " + label} />
            <button
              className="icon"
              title="حفظ الآية كبطاقة صورة"
              onClick={() => shareVerseCard(v.text, label)}
            >
              <ImageDown size={18} />
            </button>
            <button
              className={showWords ? "primary" : ""}
              onClick={() => setShowWords(!showWords)}
            >
              معاني الكلمات
            </button>
            <select
              aria-label="التفسير والترجمة"
              value={edition}
              onChange={(e) => {
                change(e.target.value);
                if (!e.target.value) setCompareEdition("");
              }}
            >
              <option value="">التفسير والترجمة</option>
              {Object.entries(editions).map(([k, t]) => (
                <option value={k} key={k}>
                  {t}
                </option>
              ))}
            </select>
            {edition && (
              <select
                aria-label="مقارنة بتفسير آخر"
                value={compareEdition}
                onChange={(e) => setCompareEdition(e.target.value)}
              >
                <option value="">+ مقارنة بتفسير آخر</option>
                {Object.entries(editions)
                  .filter(([k]) => k !== edition)
                  .map(([k, t]) => (
                    <option value={k} key={k}>
                      {t}
                    </option>
                  ))}
              </select>
            )}
          </div>
        </div>
      )}

      {showNote && (
        <div className="panel stack">
          <strong>ملاحظتك على {label}</strong>
          <textarea
            rows={3}
            placeholder="اكتب خواطرك أو تدبرك لهذه الآية…"
            value={noteDraft}
            onChange={(e) => setNoteDraft(e.target.value)}
          />
          <div className="tools">
            <button className="primary" onClick={saveNote}>
              حفظ الملاحظة
            </button>
            <button onClick={() => setShowNote(false)}>إلغاء</button>
          </div>
        </div>
      )}

      {showWords && <WordByWord v={v} />}
      {edition && !compareEdition && <Explain v={v} edition={edition} />}
      {edition && compareEdition && (
        <div
          className="gridList"
          style={{ gridTemplateColumns: "repeat(auto-fit, minmax(260px, 1fr))" }}
        >
          <Explain v={v} edition={edition} />
          <Explain v={v} edition={compareEdition} />
        </div>
      )}

      <small>
        الجزء {v.juz}
        {hizbText && ` • ${hizbText}`}
      </small>
    </section>
  );
}
