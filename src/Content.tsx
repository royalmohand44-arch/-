import { useDeferredValue, useEffect, useMemo, useState } from "react";
import {
  Check,
  Download,
  Heart,
  ImageDown,
  NotebookPen,
  RotateCcw,
  Search,
  Upload,
  Vibrate,
} from "lucide-react";
import { shareTextAsCard } from "./utils/shareCard";
import {
  beads,
  api,
  books,
  extra,
  go,
  groups,
  library,
  norm,
  put,
  toast,
  topics,
  useFile,
  useStore,
  type Hadith,
  type Verse,
  type Zikr,
} from "./data";
import {
  AdhkarService,
  DatabaseService,
  FOOD_HISN_INDICES,
  HADITH_BOOKS,
  HadithService,
  TRAVEL_HISN_INDICES,
  type PersonalNote,
} from "./services";
import { names } from "./names";
import { Save, Share, Status } from "./Reader";

const files = ["/bukhari.json", "/muslim.json"];

function useQuery(initial = "") {
  const [text, set] = useState(initial),
    term = useDeferredValue(norm(text));
  return {
    term,
    input: (
      <div className="field">
        <Search />
        <input
          type="search"
          placeholder="اكتب كلمة للبحث…"
          value={text}
          onChange={(e) => set(e.target.value)}
        />
      </div>
    ),
  };
}

function more(limit: number, set: (n: number) => void, n: number) {
  return !n ? (
    <p>لا توجد نتائج مطابقة</p>
  ) : limit < n ? (
    <button className="primary" onClick={() => set(limit + 20)}>
      عرض المزيد ({n - limit})
    </button>
  ) : null;
}

export function Hadiths({
  b,
  section,
  num,
}: {
  b: number;
  section?: string;
  num?: string;
}) {
  const meta = HADITH_BOOKS[b] || HADITH_BOOKS[0];
  const [bookState, setBookState] = useState<{
    b: number;
    data?: Hadith[];
    error?: boolean;
  }>({ b: -1 });
  const { term, input } = useQuery();
  const [limit, setLimit] = useState(12);

  useEffect(() => {
    let live = true;
    HadithService.loadBook(b).then(
      (data) => live && setBookState({ b, data }),
      () => live && setBookState({ b, error: true }),
    );
    return () => {
      live = false;
    };
  }, [b]);

  const data = bookState.b === b ? bookState.data : undefined;
  const error = bookState.b === b ? bookState.error : false;

  const items = useMemo(
    () =>
      data?.filter(([id, t, str, ar]) =>
        num
          ? id === +num
          : (!section || t === +section) &&
            (!term ||
              norm(str).includes(term) ||
              String(id) === term ||
              String(ar).split(".")[0] === term),
      ),
    [data, section, num, term],
  );

  return (
    <div className="stack">
      <div className="tools">
        {HADITH_BOOKS.map((bk) => (
          <button
            key={bk.id}
            className={b === bk.id ? "primary" : ""}
            onClick={() => go("hadith/" + bk.id)}
          >
            {bk.name} {!bk.offline && "🌐"}
          </button>
        ))}
        {b < 2 && (
          <select
            value={section || ""}
            aria-label="الكتاب والموضوع"
            onChange={(e) => go("hadith/" + b + "/" + e.target.value)}
          >
            <option value="">كل الموضوعات</option>
            {topics[b].map(
              (t, i) =>
                t && (
                  <option key={i} value={i}>
                    {t}
                  </option>
                ),
            )}
          </select>
        )}
      </div>

      <div className="noticeBox">
        <strong>{meta.name}</strong> — {meta.author} • {meta.gradeNote}
      </div>

      {!num && input}
      {!items ? (
        <Status error={error} />
      ) : (
        <>
          {items.slice(0, limit).map(([id, t, text, ar]) => {
            const topicLabel = b < 2 && topics[b][t] ? topics[b][t] : `كتاب ${t}`;
            const label = `${meta.name} • ${topicLabel} • رقم ${ar || id}${
              ar && +ar !== id ? ` (فهرس ${id})` : ``
            }`;
            return (
              <article key={`${b}-${id}-${ar}`} className="panel stack">
                <div className="between">
                  <strong>{label}</strong>
                  <div className="flex">
                    <Save
                      table="favorite_hadiths"
                      id={`hadith/${b}//${id}`}
                      label={label}
                      text={text}
                    />
                    <Share text={text + " — " + label} />
                    <button
                      className="icon"
                      title="حفظ الحديث كبطاقة صورة"
                      onClick={() =>
                        shareTextAsCard(
                          text,
                          label,
                          "« حَدِيثٌ شَرِيفٌ »",
                          "taaa-hadith",
                        )
                      }
                    >
                      <ImageDown size={17} />
                    </button>
                  </div>
                </div>
                <p className="naskh">{text}</p>
                <small>
                  {meta.shortName} • رقم الحديث: {ar || id}
                </small>
              </article>
            );
          })}
          {more(limit, setLimit, items.length)}
        </>
      )}
    </div>
  );
}

type Hisn = Zikr & { name: string };
function useAdhkar(verses: Verse[]) {
  const { data, error } = useFile<Zikr[]>("/adhkar.json");
  return {
    error,
    list: useMemo(
      () => [...(data || []), ...extra, ...AdhkarService.buildQuranicDuas(verses)],
      [verses, data],
    ),
  };
}

const today = () => new Date().toLocaleDateString("sv-SE");

export function Adhkar({
  verses,
  group = 1,
}: {
  verses: Verse[];
  group?: number;
}) {
  const { list, error } = useAdhkar(verses),
    s = useStore(),
    p =
      s.adhkar_progress?.day === today() ? s.adhkar_progress : { day: today() },
    favAdhkar: Record<string, any> = s.favorite_adhkar || {},
    vibrateOn = !!s.user_preferences?.vibrate,
    hisn = useFile<Hisn[]>("/hisn.json"),
    chapters = useMemo(() => AdhkarService.getHisnChapters(hisn.data), [hisn.data]),
    { term, input } = useQuery();

  const items = useMemo(() => {
    // 9 = Food (mapped from hisn), 10 = Travel (mapped from hisn), 11+ = full Hisn chapters
    if (group === 9) {
      return AdhkarService.filterHisnByIndices(hisn.data, FOOD_HISN_INDICES).map(
        (z, i) => ({ ...z, i, keyPrefix: "food" }),
      );
    }
    if (group === 10) {
      return AdhkarService.filterHisnByIndices(
        hisn.data,
        TRAVEL_HISN_INDICES,
      ).map((z, i) => ({ ...z, i, keyPrefix: "travel" }));
    }
    if (group >= 11) {
      const ch = chapters[group - 11];
      return (hisn.data || [])
        .map((z, i) => ({ ...z, i, keyPrefix: "hisn" }))
        .filter((x) => x.name === ch);
    }
    return list
      .map((z, i) => ({ ...z, i, keyPrefix: String(group) }))
      .filter((z) => z.type === group || (!z.type && group < 3));
  }, [group, hisn.data, chapters, list]);

  const completedCount = items.filter(
    (it) => (p[`${it.keyPrefix}-${it.i}`] || 0) >= it.count,
  ).length;
  const pct = items.length
    ? Math.round((completedCount / items.length) * 100)
    : 0;

  function increment(k: string, current: number, target: number) {
    if (current >= target) return;
    const doneNow = current + 1 >= target;
    if (vibrateOn && "vibrate" in navigator) {
      try {
        navigator.vibrate(doneNow ? [40, 30, 40] : 22);
      } catch {
        // ignore
      }
    }
    const nextProgress = { ...p, [k]: current + 1 };
    put("adhkar_progress", nextProgress);
    if (doneNow) {
      // Smoothly advance to the next unfinished zikr
      const curIdx = displayedItems.findIndex(
        (it) => `${it.keyPrefix}-${it.i}` === k,
      );
      if (curIdx >= 0) {
        const nextItem = displayedItems.slice(curIdx + 1).find((it) => {
          const nk = `${it.keyPrefix}-${it.i}`;
          return (nextProgress[nk] || 0) < it.count;
        });
        if (nextItem) {
          const nextId = `zikr-${nextItem.keyPrefix}-${nextItem.i}`;
          window.setTimeout(() => {
            const el = document.getElementById(nextId);
            if (el) {
              el.scrollIntoView({ behavior: "smooth", block: "center" });
              el.classList.add("zikrFocusPulse");
              window.setTimeout(
                () => el.classList.remove("zikrFocusPulse"),
                900,
              );
            }
          }, 180);
        } else {
          toast("أتممت جميع أذكار هذا القسم — بارك الله فيك");
        }
      }
    }
  }

  function resetGroup() {
    const next = { ...p };
    items.forEach((it) => {
      delete next[`${it.keyPrefix}-${it.i}`];
    });
    put("adhkar_progress", next);
    toast("تم تصفير عداد هذا القسم");
  }

  function toggleFavZikr(k: string, content: string, source: string) {
    const next = { ...favAdhkar };
    if (next[k]) {
      delete next[k];
      toast("تمت الإزالة من المفضلة");
    } else {
      next[k] = { label: source || "ذكر", text: content, route: "adhkar/" + group };
      toast("أُضيف الذكر إلى المفضلة");
    }
    put("favorite_adhkar", next);
  }

  const displayedItems =
    term && group >= 11
      ? (hisn.data || [])
          .map((z, i) => ({ ...z, i, keyPrefix: "hisn" }))
          .filter((x) => norm(x.name + " " + x.content).includes(term))
      : items;

  return (
    <div className="stack">
      <div className="tools">
        {groups.map((g, i) => (
          <button
            key={g}
            className={group === i + 1 ? "primary" : ""}
            onClick={() => go("adhkar/" + (i + 1))}
          >
            {g}
          </button>
        ))}
        <button
          className={group >= 11 ? "primary" : ""}
          onClick={() => go("adhkar/11")}
        >
          حصن المسلم (133 باباً)
        </button>
        <button onClick={() => go("tasbih")}>المسبحة</button>
      </div>

      <div className="panel stack">
        <div className="between">
          <strong>
            التقدم اليومي: {completedCount} من {items.length} ({pct}%)
          </strong>
          <div className="tools">
            <button
              className={vibrateOn ? "primary" : ""}
              title="الاهتزاز عند الضغط على العداد"
              onClick={() =>
                put("user_preferences", {
                  ...s.user_preferences,
                  vibrate: !vibrateOn,
                })
              }
            >
              <Vibrate size={16} /> الاهتزاز
            </button>
            <button title="تصفير القسم" onClick={resetGroup}>
              <RotateCcw size={16} /> تصفير
            </button>
          </div>
        </div>
        <div className="progressTrack">
          <div className="progressFill" style={{ width: `${pct}%` }} />
        </div>
      </div>

      {group >= 11 && (
        <>
          <h2>حصن المسلم • سعيد بن علي القحطاني</h2>
          {input}
          <select
            aria-label="أبواب حصن المسلم"
            value={group}
            onChange={(e) => go("adhkar/" + e.target.value)}
          >
            {chapters.map((title, i) => (
              <option key={title} value={i + 11}>
                {i + 1} • {title}
              </option>
            ))}
          </select>
        </>
      )}

      {!displayedItems.length && (
        <Status error={group >= 9 ? hisn.error : error} />
      )}

      {displayedItems.map(({ i, keyPrefix, content, count, source }) => {
        const k = `${keyPrefix}-${i}`;
        const n = p[k] || 0;
        const done = n >= count;
        const isFav = !!favAdhkar[k];
        return (
          <article
            id={`zikr-${k}`}
            className={`panel stack ${done ? "doneCard" : ""}`}
            key={k}
          >
            <div className="naskh">{content}</div>
            <div className="between">
              <button
                className="primary"
                disabled={done}
                onClick={() => increment(k, n, count)}
              >
                {done ? <Check size={17} /> : null}
                {done ? "مكتمل" : "تكرار"} ({n} / {count})
              </button>
              <div className="tools">
                <button
                  className="icon"
                  title="مفضلة"
                  aria-pressed={isFav}
                  onClick={() => toggleFavZikr(k, content, source)}
                >
                  <Heart size={17} fill={isFav ? "currentColor" : "none"} />
                </button>
                <Share text={`${content}\n— ${source}`} />
                <button
                  className="icon"
                  title="حفظ الذكر كبطاقة صورة"
                  onClick={() =>
                    shareTextAsCard(
                      content,
                      source,
                      "﴿ ذِكْرٌ وَدُعَاءٌ ﴾",
                      "taaa-dhikr",
                    )
                  }
                >
                  <ImageDown size={17} />
                </button>
                <button
                  className="icon"
                  title="تصفير"
                  onClick={() => put("adhkar_progress", { ...p, [k]: 0 })}
                >
                  <RotateCcw size={17} />
                </button>
              </div>
            </div>
          </article>
        );
      })}

      <small>يبدأ العد من جديد كل يوم • يعمل دون إنترنت.</small>
    </div>
  );
}

export function Tasbih({ initial }: { initial?: string }) {
  const s = useStore(),
    [z, select] = useState(beads[Number(initial)] || "سبحان الله"),
    a = s.daily_activity?.day === today() ? s.daily_activity : { day: today() },
    n = a[z] || 0,
    goal = Number(s.user_preferences?.tasbihGoal || 33),
    vibrateOn = s.user_preferences?.vibrate !== false;

  return (
    <section className="panel centered">
      <div className="tools">
        {beads.map((x) => (
          <button
            key={x}
            className={x === z ? "primary" : ""}
            onClick={() => select(x)}
          >
            {x}
          </button>
        ))}
      </div>
      <button
        aria-label="تسبيح"
        className="counter"
        onClick={() => {
          if (vibrateOn && "vibrate" in navigator) {
            try {
              navigator.vibrate(20);
            } catch {
              // ignore
            }
          }
          put("daily_activity", { ...a, [z]: n + 1 });
        }}
      >
        <span>{z}</span>
        <b>{n}</b>
        <small>الهدف: {goal}</small>
      </button>
      <div className="tools" style={{ justifyContent: "center" }}>
        <button
          className="primary"
          onClick={() => put("daily_activity", { ...a, [z]: 0 })}
        >
          <RotateCcw size={18} />
          تصفير عداد اليوم
        </button>
        <button
          className={vibrateOn ? "primary" : ""}
          onClick={() =>
            put("user_preferences", {
              ...s.user_preferences,
              vibrate: !vibrateOn,
            })
          }
        >
          <Vibrate size={16} /> اهتزاز
        </button>
      </div>
    </section>
  );
}

export function Names({ index }: { index?: string }) {
  const { term, input } = useQuery(index ? names[+index]?.[0] : "");
  const found = names.filter((x) => norm(x.join(" ")).includes(term));
  return (
    <div className="stack">
      {input}
      <small>معانٍ مختصرة للاستئناس والتدبر.</small>
      <div className="gridList">
        {found.map(([n, m]) => (
          <div className="panel centered" key={n}>
            <h2 className="naskh">{n}</h2>
            <p>{m}</p>
          </div>
        ))}
      </div>
      {!found.length && "لا توجد نتائج"}
    </div>
  );
}

export function Library() {
  return (
    <div className="stack">
      <p>أبواب وكتب مختارة من الصحيحين مع أدلة تعليمية موثقة</p>
      <div className="gridList">
        {library.map(([topic, title, author, i]) => (
          <button
            className="panel stack"
            key={topic}
            onClick={() => go("hadith/" + Number(author === "مسلم") + "/" + i)}
          >
            <small>{topic}</small>
            <h2>{title}</h2>
            <p>
              صحيح {author} • الإمام {author}
            </p>
          </button>
        ))}
      </div>

      <div className="gridList">
        <button className="panel stack" onClick={() => go("tajweed")}>
          <small>التعليم</small>
          <h2>أكاديمية التجويد</h2>
          <p>أحكام النون والميم والمدود ومخارج الحروف مع اختبارات تفاعلية.</p>
        </button>
        <button className="panel stack" onClick={() => go("hajj")}>
          <small>الفقه والمناسك</small>
          <h2>دليل الحج والعمرة</h2>
          <p>خطوات المناسك بالترتيب مع قائمة تحقق محفوظة ومراجع قرآنية ونبوية.</p>
        </button>
        <button className="panel stack" onClick={() => go("zakat")}>
          <small>الفقه التطبيقي</small>
          <h2>حاسبة الزكاة التقديرية</h2>
          <p>حساب نصاب الذهب والفضة والأموال النقدية والديون بشفافية.</p>
        </button>
      </div>

      <article className="panel stack">
        <h2>كيف تقرأ إسناد الحديث؟</h2>
        <p>
          ابحث أولاً عن ألفاظ نقل الخبر، مثل «حدثنا» و«عن». في أول حديث من صحيح
          البخاري يبدأ الطريق بالحميدي، ثم سفيان، ثم يحيى بن سعيد الأنصاري. تتبع
          الأسماء حتى تصل إلى عمر بن الخطاب رضي الله عنه. هذه السلسلة هي
          الإسناد، أما الكلام المنقول بعده فهو المتن. وقد يجمع المصنف طرقاً عدة
          لخبر واحد، فلا تتعجل في عدّ كل طريق متناً مختلفاً.
        </p>
        <button className="primary" onClick={() => go("hadith/0//1")}>
          اقرأ المثال • البخاري 1
        </button>
      </article>
    </div>
  );
}

function downloadFile(content: string, filename: string, mime: string) {
  const blob = new Blob([content], { type: mime });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

export function Saved() {
  const s = useStore();
  const notes: Record<string, PersonalNote> = s.personal_notes || {};
  const favAdhkar: Record<string, any> = s.favorite_adhkar || {};

  function onImportFile(e: React.ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    if (!file) return;
    file
      .text()
      .then((text) => {
        const count = DatabaseService.importJson(text);
        toast(`تم استيراد ${count} قسم بيانات بنجاح`);
      })
      .catch(() => toast("تعذر قراءة الملف. تأكد أنه نسخة احتياطية صالحة."));
    e.target.value = "";
  }

  return (
    <div className="stack">
      <section className="panel between" style={{ flexWrap: "wrap" }}>
        <div>
          <h3>تصدير واستيراد البيانات</h3>
          <small>احفظ نسخة احتياطية من علاماتك وملاحظاتك ومفضلاتك</small>
        </div>
        <div className="tools">
          <button
            className="primary"
            onClick={() => {
              downloadFile(
                DatabaseService.exportJson(),
                `taaa-backup-${today()}.json`,
                "application/json",
              );
              toast("تم تصدير النسخة الاحتياطية JSON");
            }}
          >
            <Download size={16} /> تصدير JSON
          </button>
          <button
            onClick={() => {
              downloadFile(
                DatabaseService.exportMarkdown(),
                `taaa-notes-${today()}.md`,
                "text/markdown;charset=utf-8",
              );
              toast("تم تصدير الملاحظات Markdown");
            }}
          >
            <Download size={16} /> تصدير نصي
          </button>
          <label className="btnLabel">
            <Upload size={16} /> استيراد JSON
            <input
              type="file"
              accept="application/json"
              hidden
              onChange={onImportFile}
            />
          </label>
        </div>
      </section>

      {["bookmarks", "favorite_verses", "favorite_hadiths"].map((table, i) => (
        <FragmentList
          key={table}
          title={["علامات القراءة", "الآيات المفضلة", "الأحاديث المفضلة"][i]}
          table={table}
          items={s[table] || {}}
        />
      ))}

      <div className="panel stack">
        <h2>
          <Heart size={18} style={{ display: "inline", verticalAlign: "middle" }} />{" "}
          الأذكار المفضلة
        </h2>
        {Object.keys(favAdhkar).length ? (
          Object.entries(favAdhkar).map(([id, item]) => (
            <div className="between row" key={id}>
              <button onClick={() => go(item.route || "adhkar")}>
                <strong>{item.label}</strong>
                <p className="line-clamp-2">{item.text}</p>
              </button>
              <button
                className="icon"
                title="إزالة"
                onClick={() => {
                  const next = { ...favAdhkar };
                  delete next[id];
                  put("favorite_adhkar", next);
                }}
              >
                <Heart size={17} fill="currentColor" />
              </button>
            </div>
          ))
        ) : (
          <small>لا توجد أذكار مفضلة بعد</small>
        )}
      </div>

      <div className="panel stack">
        <h2>
          <NotebookPen
            size={18}
            style={{ display: "inline", verticalAlign: "middle" }}
          />{" "}
          الملاحظات الشخصية
        </h2>
        {Object.keys(notes).length ? (
          Object.values(notes).map((n) => (
            <div className="between row" key={n.id}>
              <button onClick={() => go(n.route)}>
                <strong>{n.label}</strong>
                <p>{n.note}</p>
                <small className="line-clamp-1">{n.excerpt}</small>
              </button>
              <button
                className="icon"
                title="حذف الملاحظة"
                onClick={() => {
                  const next = { ...notes };
                  delete next[n.id];
                  put("personal_notes", next);
                }}
              >
                <RotateCcw size={16} />
              </button>
            </div>
          ))
        ) : (
          <small>لا توجد ملاحظات بعد. يمكنك إضافة ملاحظة على أي آية من شاشة المصحف.</small>
        )}
      </div>
    </div>
  );
}

function FragmentList({ title, table, items }: any) {
  return (
    <div className="panel stack">
      <h2>{title}</h2>
      {Object.keys(items).length ? (
        Object.keys(items).map((id) => (
          <div className="between row" key={id}>
            <button onClick={() => go(id)}>
              <strong>{items[id].label}</strong>
              <p className="line-clamp-2">{items[id].text}</p>
            </button>
            <Save {...items[id]} id={id} table={table} />
          </div>
        ))
      ) : (
        <small>لا توجد عناصر محفوظة بعد</small>
      )}
    </div>
  );
}

type Result = [string, string, string];

export function GlobalSearch({ verses }: { verses: Verse[] }) {
  const { term, input } = useQuery(),
    [category, filter] = useState(0),
    [limit, set] = useState(18),
    { list } = useAdhkar(verses),
    active = term.length >= 2,
    hisn = useFile<Hisn[]>("/hisn.json"),
    a = useFile<Hadith[]>(active ? files[0] : ""),
    b = useFile<Hadith[]>(active ? files[1] : ""),
    t = useFile<any>(active ? api + "quran/ar.muyassar" : "");

  const groupsFound = useMemo(() => {
    const output: Result[][] = [[], [], [], [], [], [], []];
    if (!active) return output;
    function add(i: number, title: string, text: string, path: string) {
      if (norm(title).includes(term) || norm(text).includes(term))
        output[i].push([title, text, path]);
    }
    verses.forEach((v) =>
      add(1, v.name + " : " + v.id, v.text, "read/" + v.num),
    );
    [a, b].forEach((h, i) =>
      h.data?.forEach(([num, k, text]) =>
        add(
          2,
          books[i] + " • " + (topics[i][k] || "") + " " + num,
          text,
          `hadith/${i}//${num}`,
        ),
      ),
    );
    list.forEach((z) =>
      add(3, groups[(z.type || 1) - 1] || "ذكر", z.content, "adhkar/" + (z.type || 1)),
    );
    const chapters = [...new Set(hisn.data?.map((x) => x.name))];
    hisn.data?.forEach((z) =>
      add(3, z.name, z.content, "adhkar/" + (11 + chapters.indexOf(z.name))),
    );
    names.forEach(([name, text], i) => add(4, name, text, "names/" + i));
    library.forEach(([topic, title, author, k]) =>
      add(
        5,
        topic,
        title + " • " + author,
        "hadith/" + Number(author === "مسلم") + "/" + k,
      ),
    );
    t.data?.data?.surahs?.forEach((s: any) =>
      s.ayahs.forEach((v: any) =>
        add(
          6,
          s.name + " : " + v.numberInSurah,
          v.text,
          "read/" + v.number + "/explain",
        ),
      ),
    );
    output[0] = output.slice(1).flat();
    return output;
  }, [term, hisn.data, a.data, b.data, list, t.data, verses, active]);

  const results = groupsFound[category];
  return (
    <div className="stack">
      {input}
      <div className="tools">
        {[
          "الكل",
          "القرآن",
          "الحديث",
          "الأذكار",
          "الأسماء",
          "المكتبة",
          "التفسير",
        ].map((x, i) => (
          <button
            className={category === i ? "primary" : ""}
            key={x}
            onClick={() => {
              filter(i);
              set(18);
            }}
          >
            {x} {active && `(${groupsFound[i].length})`}
          </button>
        ))}
      </div>
      {!active ? (
        <p>أدخل حرفين على الأقل للبحث الشامل في القرآن والحديث والأذكار والتفسير.</p>
      ) : (
        <>
          {[a, b, t].map(
            (f, i) =>
              !f.data && (
                <small key={i}>
                  {books[i] || "التفسير الميسر"}:{" "}
                  {f.error ? "غير متاح حالياً" : "جارٍ البحث…"}
                </small>
              ),
          )}
          {results.slice(0, limit).map(([title, text, path], i) => (
            <button className="panel" key={i} onClick={() => go(path)}>
              <strong>{title}</strong>
              <p className="naskh line-clamp-3">{text}</p>
            </button>
          ))}
          {more(limit, set, results.length)}
        </>
      )}
    </div>
  );
}
