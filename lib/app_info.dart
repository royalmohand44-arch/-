/// Centralized application metadata for TAA'A.
abstract final class AppInfo {
  static const String appName = 'طاعة';
  static const String appNameEn = "TAA'A";
  static const String version = '2.14.0';
  static const int buildNumber = 20;
  static const String developer = 'MR1 | مهند';
  static const String developerInstagramHandle = '@iammuhannd';
  static const String developerInstagramUrl =
      'https://www.instagram.com/iammuhannd?lqvp=eTdkejRqMnBmYXc2';
  static const String latestReleaseUrl =
      'https://github.com/royalmohand44-arch/taaa/releases/latest';
  static const String latestApkDownloadUrl =
      'https://github.com/royalmohand44-arch/taaa/releases/latest/download/MR1-TAAA.apk';
  static const String tagline = 'رفيق المسلم اليومي';

  /// Ready-to-send share message with direct APK download & developer profile.
  static String get shareMessage => '''
🌙 تطبيق $appName | $appNameEn — $tagline

✨ تطبيق إسلامي شامل بتصميم هادئ ومميز، يجمع لك:
• المصحف الشريف بخط المدينة مع التفسير
• مواقيت الصلاة الدقيقة والأذان باختيار مؤذن لكل صلاة
• أذكار الصباح والمساء وحصن المسلم مع الانتقال التلقائي
• القبلة، السبحة الإلكترونية، خطة الختمة، التلاوات والأحاديث

📲 رابط التحميل المباشر لأحدث نسخة (APK للأندرويد):
$latestApkDownloadUrl

📦 صفحة الإصدارات والتحديثات:
$latestReleaseUrl

👨‍💻 تطوير وتصميم: $developer
📸 حساب المطور على إنستغرام:
$developerInstagramUrl

صدقة جارية بإذن الله — شاركه مع من تحب 🤍''';
}
