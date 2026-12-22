# تقرير التوافق وتكامل Shorebird OTA لتطبيق طاعة | TAA'A

> **آخر تحديث:** 2026-12-22
> **الفرع المستخدم:** `arena/29933f91-repo` *(لم يتم تنفيذ Merge إلى `main` أو نشر عام إلى `TAAA-APK` بعد؛ بانتظار موافقتك الصريحة)*
> **أول Baseline Release مسجّل على Shorebird:** **`2.14.0+20`** (`applicationId = "app.mr1.taaa"`)

---

## 1. الحالة الحالية الموثّقة فعليًا

| العنصر | القيمة / الحالة المؤكّدة |
|---|---|
| **`shorebird.yaml`** | `app_id: c00124ae-015b-41bd-af40-14c9214c09e8` • `auto_update: false` (`flutter_version:` غير مثبت في الملف؛ مُرّر صراحةً `3.50.3` عند بناء الـ Baseline) |
| **مؤسسة Shorebird** | `MR1 طاعة (id=66607)` — نجح `shorebird-init.yml` في تشغيل `50887867004` |
| **Toolchain المؤكّد** | **`Shorebird 1.6.160`** • **`Flutter 3.50.3 • channel stable`** |
| **AGP / Gradle / Kotlin** | `com.android.application: 9.1.1`, `kotlin: 2.2.20`, مع `android.builtInKotlin=false` و`android.newDsl=false` في `android/gradle.properties` |
| **أول Baseline Release حقيقي** | Run **`51162412740`** (`conclusion: success`, `8m57s`) — **`SHOREBIRD_RELEASE_VERSION=2.14.0+20`** |
| **Baseline Commit SHA** | **`64a6c402bd118a55b8db07ac25d9d0889f17bf30`** |
| **تطابق شهادة التوقيع** | `APK_SIGNER_SHA256=2e32c2d03d092dd8827861895c76ea07348c9c19136bf8950a39b56127e19948` — **`APK_FINGERPRINT_MATCH=VERIFIED`** (مطابقة لـ `v2.13.0` بتأكيد المالك) |
| **Artifact الجاهز** | **`MR1-TAAA-Shorebird-Release-2.14.0`** (`157,635,633` بايت: `MR1-TAAA.apk`, `app-release.apk`, `app-release.aab`) |
| **مستودع `TAAA-APK`** | `https://github.com/royalmohand44-arch/TAAA-APK` (**Public** — ما زال بـ `0` إصدارات بانتظار موافقة النشر) |
| **Gradle Cache** | مفعّل via `actions/cache@v4` على `~/.gradle/caches/modules-2` و`~/.gradle/wrapper` لتفادي أخطاء Maven Central `HTTP 429` |

---

## 2. مسارات GitHub Actions المعتمدة (كلها يدوية `workflow_dispatch`)

1. **`.github/workflows/shorebird-init.yml`** — تهيئة أولية لمرة واحدة (اكتملت بنجاح في `50887867004`).
2. **`.github/workflows/shorebird-full-release.yml`** — بناء وتسجيل إصدار **Shorebird Baseline** كامل (`AAB + APK` في أمر واحد) مع خيار `dry_run` افتراضي `true` وفحص `expected_sha256` ومنع أي fallback إلى `debug.keystore`.
   - ⚠️ **لا تُعِد تشغيله على `2.14.0+20`** لأن الرقم مسجّل بالفعل على Shorebird (سيرفض بـ `release already exists`).
3. **`.github/workflows/shorebird-publish-artifact.yml`** — نشر Artifact **مبني ومسجّل مسبقًا** (مثل `MR1-TAAA-Shorebird-Release-2.14.0` من Run `51162412740`) إلى `royalmohand44-arch/TAAA-APK` **دون** إعادة تشغيل `shorebird release android`. يرفض أي Artifact يحتوي على `DRY-RUN` ويعيد التحقق من `versionName`, `versionCode`, `package`, `cmp -s`, و`SHA-256`.
4. **`.github/workflows/shorebird-ota-patch.yml`** — نشر تحديثات **Dart-only OTA Patch** بعد التأكد عبر `git diff` التراكمي منذ `baseline_ref` من عدم وجود أي تغييرات Native / Android / iOS / Assets / Fonts / `pubspec.*` / `shorebird.yaml`. يدعم `dry_run` افتراضي `true`.
5. **`.github/workflows/flutter-release.yml`** — مسار احتياطي يدوي بدون fallback لمفتاح debug وموحّد مع محلّل `apksigner` لإصدارات `build-tools 34..37`.

---

## 3. خطوات النشر والدمج والتحديث الأولى

### أ) قبل الدمج إلى `main` (حرج جدًا)
- ادمج فرع `arena/29933f91-repo` إلى `main` باستخدام **Merge Commit عادي (`--merge`) وليس Squash أو Rebase**.
  - السبب: `shorebird-ota-patch.yml` يتحقق عبر `git merge-base --is-ancestor "$BASELINE_COMMIT" HEAD`. استخدام Squash Merge يغيّر SHA ويكسر علاقة النسب مع `64a6c402bd118a55b8db07ac25d9d0889f17bf30`.
- بعد الدمج بـ `--merge`، يُفضّل إنشاء Tag **`v2.14.0`** على الـ commit **`64a6c402bd118a55b8db07ac25d9d0889f17bf30`** نفسه.

### ب) نشر أول APK جاهز (`v2.14.0`) إلى `TAAA-APK`
شغّل **`Shorebird Publish Verified Release Artifact (TAAA-APK)`** بالمدخلات:
- `source_run_id`: `51162412740`
- `artifact_name`: `MR1-TAAA-Shorebird-Release-2.14.0`
- `version`: `2.14.0`
- `build_number`: `20`
- `expected_sha256`: `2e32c2d03d092dd8827861895c76ea07348c9c19136bf8950a39b56127e19948`
- `publish_to_taaa_apk`: `true` *(يتطلب وجود Secret `TAAA_APK_REPO_TOKEN` بصلاحية `Contents: Read & Write` على `TAAA-APK` فقط)*

### ج) إطلاق أول OTA Patch (تعديلات Dart فقط)
1. أضف تعديل Dart حقيقي بعد الـ Baseline.
2. شغّل **`Shorebird OTA Patch (Android)`** أولًا بـ `dry_run: true`:
   - `release_version`: `2.14.0+20`
   - `baseline_ref`: `64a6c402bd118a55b8db07ac25d9d0889f17bf30` *(أو `v2.14.0` بعد إنشائه)*
   - `track`: `stable`
   - `dry_run`: `true` ثم بعد التأكد `false`

---

## 4. خطة الاختبار الميداني على جهاز Android حقيقي
1. ثبّت `MR1-TAAA.apk` من `v2.14.0` فوق `v2.13.0` وتأكد من عدم فقدان البيانات/الإعدادات/الختمة.
2. افتح التطبيق وتأكد من ظهور **`الإصدار 2.14.0 (20)`** داخل **الإعدادات ← التحديثات الذكية (OTA)**.
3. بعد إطلاق أول Patch حقيقي، افتح التطبيق مع الإنترنت وانتظر تنزيل التحديث وظهور بانر *"تحديث جاهز للتطبيق"*.
4. أغلق التطبيق بالكامل وأعد فتحه وتأكد من تطبيق التعديل وظهور **`#1`** في **الإعدادات ← التحديثات الذكية (OTA)**.
5. افصل الإنترنت وافتح التطبيق وتأكد أنه يعمل بشكل طبيعي بدون أخطاء.
6. جرّب منبه أذان قريب وتأكد من ظهور الشاشة الكاملة دون إشعار أو صوت مكرر.
