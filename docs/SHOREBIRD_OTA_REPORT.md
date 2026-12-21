# تقرير التوافق وتكامل Shorebird OTA لتطبيق طاعة | TAA'A

> **تاريخ التقرير:** 2026-12-21  
> **الفرع المستخدم:** `arena/29933f91-repo` *(ملاحظة: بيئة Arena تُقيّد العمل على فرع الجلسة الحالي فقط ولا تسمح بإنشاء أو دفع فرع `feature/shorebird-ota`، ولم يتم تنفيذ أي Merge أو نشر إصدار للمستخدمين).*  
> **الإصدار الحالي المفحوص:** `2.13.0+19` (`applicationId = "app.mr1.taaa"`)

---

## 1. المرحلة الأولى — تقرير فحص المشروع والتوافق مع Shorebird

| العنصر | الحالة الفعلية في المستودع | التوافق مع Shorebird OTA |
|---|---|---|
| **هوية التطبيق** | `app.mr1.taaa` (`minSdk = 23`, `targetSdk = flutter.targetSdkVersion`) | ✅ متوافق تماماً (محفوظ دون تغيير) |
| **إصدار Dart/Flutter** | `sdk: ">=3.4.0 <4.0.0"`، يُبنى على `channel: stable` | ✅ متوافق تماماً |
| **الاعتماديات الأصلية (Native Plugins)** | `adhan`, `geolocator`, `flutter_local_notifications`, `android_alarm_manager_plus`, `just_audio`, `audio_session`, `shared_preferences`, `hive_flutter`, `path_provider`, `sensors_plus`, `share_plus`, `url_launcher`, `wakelock_plus` | ✅ متوافق — **لكن** أي تحديث أو إضافة مكتبة Native جديدة يستلزم Full Release APK |
| **كود Android مخصص** | `MainActivity.kt`, `AdhanOverlayService.kt`, `AdhanOverlayReceiver.kt`, `TaaaPrayerWidgetProvider.kt` | ✅ متوافق — **لكن** أي تعديل عليه يستلزم Full Release APK |
| **الأصول المضمّنة (`assets/`)** | `data/` (`4.3M`), `images/` (`1.7M`), `fonts/` (`1.7M`), `audio/` (`1.1M`) | ✅ متوافق — إضافة عائلة خطوط جديدة أو ملفات صوت/صور كبيرة تتطلب Full Release APK |
| **Gradle & AGP** | `com.android.application: 9.1.1`, `kotlin: 2.2.20`, `minifyEnabled false`, `shrinkResources false` | ✅ يعمل — يجب التأكد عند أول `shorebird release android` من توافق نسخة محرك Shorebird مع AGP 9.1.1 |
| **التوقيع الحالي** | يعتمد على GitHub Secrets: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` | ⚠️ **حرج:** تعذّرت قراءة قائمة Secrets (`HTTP 403`) من هذا الـ integration؛ يجب التأكد قبل نشر أي APK من وجود المفاتيح الأربعة، ولن يُستخدم `debug.keystore` أبداً في `shorebird-full-release.yml` |
| **مستودع التوزيع `TAAA-APK`** | `https://github.com/royalmohand44-arch/TAAA-APK` (**Public**، يحتوي `README.md` فقط ولا توجد عليه إصدارات بعد) | ✅ جاهز لاستقبال الإصدارات عبر `TAAA_APK_REPO_TOKEN` مستقل ومحدود الصلاحيات |
| **GitHub Actions الحالية** | `flutter-pr-validation.yml`, `flutter-release.yml` | ✅ لم تُستبدل أو تُحذف؛ أُضيف مساران يدويان مستقلان (`shorebird-full-release.yml`, `shorebird-ota-patch.yml`) |
| **مشكلة تكرار إشعارات الأذان** | كان `notification_service.dart` يُطلق 3 أنظمة متزامنة (`zonedSchedule` + `AndroidAlarmManager` + `AdhanOverlayReceiver`) | ✅ **تم إصلاحها بالكامل** في هذه الجولة |

---

## 2. الملفات الجديدة والمعدّلة

### ملفات جديدة
- `shorebird.yaml` — إعداد Shorebird الرسمي (`auto_update: false` لتجنّب التعارض مع `UpdateService`).
- `lib/services/update_service.dart` — خدمة غير حاجزة مبنية حصرياً على `ShorebirdUpdater` (`shorebird_code_push: ^2.0.7`).
- `.github/workflows/shorebird-full-release.yml` — Workflow 1 لبناء وتحقق ونشر الإصدار الكامل إلى `TAAA-APK` (يدوي فقط).
- `.github/workflows/shorebird-ota-patch.yml` — Workflow 2 لفحص التعديلات ونشر Shorebird OTA Patch (يدوي فقط).
- `docs/SHOREBIRD_OTA_REPORT.md` — هذا التقرير.

### ملفات معدّلة
- `pubspec.yaml` — إضافة `shorebird_code_push: ^2.0.7` وتسجيل `shorebird.yaml` في `assets:`.
- `lib/app_state.dart` و `lib/main.dart` — تسجيل `UpdateService` وتشغيل الفحص الصامت غير الحاجز في الخلفية.
- `lib/screens/main_shell.dart` — بانر هادئ لمرة واحدة عند جاهزية Patch + استقبال `consumePendingAdhan` لفتح شاشة الأذان الكاملة داخل التطبيق.
- `lib/screens/settings_screen.dart` — بطاقة **التحديثات الذكية (OTA)** تعرض الإصدار الحالي ورقم الـ Patch وزر فحص يدوي.
- `lib/services/notification_service.dart` — منع تكرار صوت/إشعار الأذان عند تفعيل شاشة الأذان الكاملة، وتمرير `prayerIndex` و `voiceName`.
- `lib/screens/prayer_screen.dart` — تمرير `prayerIndex` و `voiceName` المخصص في معاينة الـ overlay الأصلي.
- `android/app/src/main/kotlin/app/mr1/taaa/AdhanOverlayReceiver.kt` — حفظ منبهات الـ Overlay وإعادة جدولتها بعد `BOOT_COMPLETED` / `MY_PACKAGE_REPLACED` مع منع التكرار، احترام المنطقة الزمنية وصلاحية Overlay وكتم الصوت في مسار `!canOverlay`، دون المساس بالمنبهات المحلية.
- `android/app/src/main/kotlin/app/mr1/taaa/AdhanOverlayService.kt` — مطابقة كاملة لشاشة المعاينة (`AdhanOverlayScreen`): خلفية Ken Burns، نجوم/ذرات نور متحركة، شعار مسجد vector ذهبي بدل الإيموجي، 3 حلقات نبض ذهبية، خط `Elgharib5Prayers` بتوهج ذهبي، خط `UthmanicHafs` للنداء والدعاء، عرض اسم الأذان المدمج الفعلي (`R.raw.azan` — ناصر القطامي) بصدق، زر إعادة الأذان/كتم الصوت، وقناة foreground صامتة `IMPORTANCE_LOW`.
- `android/app/src/main/kotlin/app/mr1/taaa/MainActivity.kt` — دعم `prayerIndex` و `voiceName` و `consumePendingAdhan`.

---

## 3. إعدادات GitHub Secrets المطلوبة (في مستودع `taaa`)

| Secret | الوصف |
|---|---|
| `SHOREBIRD_TOKEN` | مفتاح API من Shorebird Console (`Account -> API Keys`). |
| `KEYSTORE_BASE64` | نفس ملف الـ Keystore الأصلي الموقّع به الإصدارات السابقة (بصيغة Base64). |
| `KEYSTORE_PASSWORD` | كلمة مرور ملف الـ Keystore. |
| `KEY_ALIAS` | الاسم المستعار لمفتاح التوقيع. |
| `KEY_PASSWORD` | كلمة مرور المفتاح. |
| `TAAA_APK_REPO_TOKEN` | Fine-grained PAT بصلاحية `Contents: Read & Write` على مستودع **`TAAA-APK` فقط**. |

> لا تشارك أياً من هذه الأسرار داخل المحادثة أو الكود.

---

## 4. خطوات التفعيل والتشغيل خطوة بخطوة

### أ) تهيئة Shorebird (مرة واحدة محلياً)
```bash
# تثبيت Shorebird CLI: https://docs.shorebird.dev/
shorebird login
shorebird init
# استبدل REPLACE_WITH_YOUR_SHOREBIRD_APP_ID في shorebird.yaml بالـ app_id الحقيقي ثم ارفع التعديل
```

### ب) إصدار APK تأسيسي (المسار B — Full Release)
1. ارفع رقم `version:` في `pubspec.yaml` عند الحاجة (مثلاً `2.14.0+20`).
2. من GitHub Actions شغّل **`Shorebird Full Release (Android APK & AAB -> TAAA-APK)`**.
3. اختر `publish_to_taaa_apk: true` فقط عندما تكون جاهزاً للنشر على `TAAA-APK`.
4. يتحقق الـ Workflow تلقائياً من وجود `KEYSTORE_BASE64` و `SHOREBIRD_TOKEN` ويشغّل `flutter analyze` و `flutter test` و `apksigner verify`.

### ج) نشر تحديث OTA صغير (المسار A — Patch)
عند تعديل كود **Dart فقط** (بدون تغيير `android/` أو `ios/` أو `assets/fonts/` أو `pubspec.yaml`):
1. ادمج التعديل على الفرع الرئيسي.
2. من GitHub Actions شغّل **`Shorebird OTA Patch (Android)`**.
3. أدخل `release_version` المطابق تماماً للإصدار المثبت عند المستخدمين (مثلاً `2.14.0+20`).
4. يفحص الـ Workflow التعديلات تلقائياً ويحذّر/يوقف التنفيذ لو وُجدت تغييرات Native تتطلب APK كاملاً.

---

## 5. خطة الاختبار الميداني على جهاز Android حقيقي
1. ثبّت الـ Release التأسيسي المبني عبر Shorebird فوق الإصدار السابق (تأكد من تطابق شهادة التوقيع وعدم فقدان الأذكار/الختمة/الإعدادات/الموقع).
2. افتح التطبيق وتأكد من عمله بشكل طبيعي بدون أي تأخير في الـ Splash.
3. تأكد من ظهور `الإصدار ...` داخل **الإعدادات ← التحديثات الذكية (OTA)**.
4. عدّل نصاً صغيراً في Dart وانشر Patch تجريبياً يستهدف نفس `release_version`.
5. أغلق التطبيق وافتحه مع الإنترنت → تأكد من تنزيل التحديث وظهور بانر *"تحديث جاهز للتطبيق"*.
6. أغلق التطبيق بالكامل وأعد فتحه → تأكد من تطبيق التعديل ورقم `#Patch` في الإعدادات.
7. افصل الإنترنت وافتح التطبيق → تأكد أنه يعمل طبيعياً بدون أي أخطاء.
8. جرّب ضبط أذان قريب (ومع صلاحية العرض فوق التطبيقات) → تأكد من ظهور الشاشة الكاملة المطابقة للمعاينة **بدون أي إشعار مكرر أو صوت مزدوج**.

---

## 6. مشكلات متبقية تحتاج تدخلك قبل أول نشر OTA
1. **تشغيل `shorebird init`** من حسابك لاستبدال `REPLACE_WITH_YOUR_SHOREBIRD_APP_ID` في `shorebird.yaml`.
2. **إضافة `SHOREBIRD_TOKEN` و `TAAA_APK_REPO_TOKEN`** في GitHub Secrets والتأكد من وجود `KEYSTORE_*` الأربعة.
3. **التحقق من توافق AGP `9.1.1` / Kotlin `2.2.20`** مع نسخة Flutter المضمّنة في Shorebird عند أول تشغيل لـ `shorebird release android`.
4. **ملاحظة الفرع:** التعديلات حالياً على فرع الجلسة `arena/29933f91-repo` (بدون merge وبدون نشر أي إصدار)؛ يمكنك مراجعة الـ PR أولاً ثم اعتماد الدمج عند موافقتك.
