# MR1 طاعة | TAA'A

> **نورٌ في يومك، ورفيقٌ في رحلتك.**

منصة إسلامية شاملة مبنية بـ **React + TypeScript + Vite + Tailwind CSS + PWA + IndexedDB** مع دعم اختياري لـ **Supabase**.

## التشغيل السريع

- المتطلبات: Node 20.19+ أو 22.12+.
- التثبيت: `npm ci`
- التطوير: `npm run dev`
- فحص الأنواع: `npx tsc --noEmit`
- البناء: `npm run build`
- المعاينة: `npm run preview`

راجع `.env.example` لتفعيل المزامنة السحابية الاختيارية عبر Supabase (`VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`). يعمل التطبيق بالكامل في **وضع الضيف** دون أي مفاتيح سرية أو حساب.

## المعمارية والخدمات (`src/services/`)

- `CacheService`: إدارة التخزين المؤقت في الذاكرة وIndexedDB وتحميل حزمة النصوص دون إنترنت.
- `DatabaseService`: إدارة الحالة المحلية، المزامنة السحابية الاختيارية مع Supabase، وتصدير/استيراد JSON وMarkdown.
- `QuranService`: تحميل 114 سورة / 6,236 آية / 604 صفحات / 30 جزءاً مع إثراء الحزب والربع والسجدة ومعاني الكلمات من AlQuran Cloud وQuran Foundation / Quran.com API v4 عند الاتصال.
- `TafsirService`: التفاسير والترجمات من AlQuran Cloud وQuranEnc (`arabic_mokhtasar`, `ar.muyassar`, `ar.jalalayn`, `english_saheeh`, `en.sahih`, `en.asad`).
- `AudioService`: مشغل صوتي مستمر مع دعم MP3Quran API v3/v4 (القراء والروايات والسور الكاملة) وCDN Islamic Network (تلاوة الآيات) وقوائم التشغيل وسرعة التشغيل والتكرار وحفظ آخر موضع استماع.
- `HadithService`: صحيح البخاري (7,580) وصحيح مسلم (7,360) محلياً، وتحميل اختياري للسنن الأربعة (أبو داود، الترمذي، النسائي، ابن ماجه) من Hadith API عند الاتصال.
- `AdhkarService`: أذكار الصباح والمساء والنوم والاستيقاظ والصلاة وبعد الصلاة والأدعية القرآنية والنبوية وأذكار الطعام والسفر و133 باباً من حصن المسلم.
- `PrayerService`: حساب فلكي محلي عبر Adhan JS (مع ضبط مذهب العصر: الجمهور/الحنفي) وإمكانية التحقق عبر AlAdhan API عند الاتصال.
- `QiblaService`: حساب زاوية القبلة والمسافة إلى الكعبة المشرفة والاتجاه اللفظي مع بوصلة تفاعلية عند دعم الجهاز.
- `CalendarService`: التقويم الهجري والميلادي الشهري (أم القرى) والمناسبات الهجرية.

## قاعدة البيانات (Supabase)

يحتوي ملف `supabase.sql` على جميع الجداول المطلوبة مع تفعيل سياسات أمان الصفوف (RLS):
`profiles`, `bookmarks`, `reading_progress`, `favorite_verses`, `favorite_hadiths`, `favorite_surahs`, `user_preferences`, `adhkar_progress`, `khatma_progress`, `personal_notes`, `hifz_progress`, `playlists`, `daily_activity`, `notifications`.

> **تنبيه**: في حال وجود مشروع Supabase سابق ببنية `profiles` مختلفة، راجع الجداول قبل تنفيذ `supabase.sql`.

## مصادر البيانات والتراخيص

- **القرآن الكريم**: `public/quran.json` — Risan Quran JSON 3.1.2 (CC BY-SA 4.0) مع ترقيم الصفحات والأجزاء والآيات وفق AlQuran Cloud.
- **الحديث الشريف**: `public/bukhari.json`, `public/muslim.json` — fawazahmed0 Hadith API (Unlicense).
- **الأذكار وحصن المسلم**: Seen Arabic وAbdellah Sellam HisnElMuslim (MIT — التراخيص في `public/Seen.txt` و`public/Hisn.txt`).
- **التفاسير والتلاوات المباشرة**: AlQuran Cloud, QuranEnc, Quran.com API v4, MP3Quran API, AlAdhan API.
- **الحساب الفلكي المحلي**: Adhan JS (MIT).
