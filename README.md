# طاعة | TAA'A (Flutter)

تطبيق إسلامي شامل مبني بـ **Flutter (Dart)** لنظامي Android وiOS.

## المزايا الرئيسية
- **مواقيت الصلاة دون إنترنت:** حساب محلي دقيق عبر حزمة `adhan` (`CalculationMethod.egyptian` افتراضياً) و`geolocator`، مع `AlAdhan API` كاحتياطي وجدول شهري محفوظ في `Hive`.
- **أذان وإشعارات موثوقة في الخلفية:** `flutter_local_notifications` + `timezone` + `android_alarm_manager_plus` مع صوت أذان **ناصر القطامي** مدمج في `assets/audio/azan.mp3` و`android/app/src/main/res/raw/azan.mp3`.
- **14 صوت أذان:** ناصر القطامي مدمج مع التطبيق ويعمل بدون إنترنت، و13 مؤذناً إضافياً للتحميل عند الرغبة.
- **القرآن الكريم والتلاوات:** مصحف كامل 604 صفحة بخط عثماني محلي مع حفظ العلامات، بالإضافة إلى التلاوات والإذاعات المباشرة عبر `just_audio`.
- **الأذكار وحصن المسلم والسبحة وأسماء الله وخطة الختمة:** متوفرة بالكامل دون إنترنت مع واجهة عربية `RTL` متجاوبة للهواتف والأجهزة اللوحية.
- **بوصلة القبلة:** عبر `sensors_plus` وحساب زاوية القبلة والمسافة إلى الكعبة المشرفة.

## البناء المحلي
```bash
flutter pub get
flutter analyze
flutter build apk --release
```

## الإصدار التلقائي (GitHub Actions)
عند الدفع إلى فرع `main`، يقوم ملف `.github/workflows/flutter-release.yml` ببناء `app-release.apk` تلقائياً ونشره في **GitHub Releases**.
