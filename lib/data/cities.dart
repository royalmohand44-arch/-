import '../models/prayer_models.dart';

const List<CityPreset> kCities = [
  CityPreset('القاهرة', 30.0444, 31.2357, 'Africa/Cairo'),
  CityPreset('بنها', 30.4660, 31.1848, 'Africa/Cairo'),
  CityPreset('الجيزة', 30.0131, 31.2089, 'Africa/Cairo'),
  CityPreset('الإسكندرية', 31.2001, 29.9187, 'Africa/Cairo'),
  CityPreset('طنطا', 30.7865, 31.0004, 'Africa/Cairo'),
  CityPreset('الزقازيق', 30.5877, 31.5020, 'Africa/Cairo'),
  CityPreset('المنصورة', 31.0409, 31.3785, 'Africa/Cairo'),
  CityPreset('أسيوط', 27.1809, 31.1837, 'Africa/Cairo'),
  CityPreset('أسوان', 24.0889, 32.8998, 'Africa/Cairo'),
  CityPreset('مكة المكرمة', 21.3891, 39.8579, 'Asia/Riyadh'),
  CityPreset('المدينة المنورة', 24.4672, 39.6112, 'Asia/Riyadh'),
  CityPreset('الرياض', 24.7136, 46.6753, 'Asia/Riyadh'),
  CityPreset('جدة', 21.4858, 39.1925, 'Asia/Riyadh'),
  CityPreset('الدمام', 26.4207, 50.0888, 'Asia/Riyadh'),
  CityPreset('القدس', 31.7683, 35.2137, 'Asia/Jerusalem'),
  CityPreset('عمّان', 31.9539, 35.9106, 'Asia/Amman'),
  CityPreset('بغداد', 33.3152, 44.3661, 'Asia/Baghdad'),
  CityPreset('دمشق', 33.5138, 36.2765, 'Asia/Damascus'),
  CityPreset('بيروت', 33.8938, 35.5018, 'Asia/Beirut'),
  CityPreset('دبي', 25.2048, 55.2708, 'Asia/Dubai'),
  CityPreset('أبو ظبي', 24.4539, 54.3773, 'Asia/Dubai'),
  CityPreset('الكويت', 29.3759, 47.9774, 'Asia/Kuwait'),
  CityPreset('المنامة', 26.2285, 50.5860, 'Asia/Bahrain'),
  CityPreset('الدوحة', 25.2854, 51.5310, 'Asia/Qatar'),
  CityPreset('مسقط', 23.5880, 58.3829, 'Asia/Muscat'),
  CityPreset('صنعاء', 15.3694, 44.1910, 'Asia/Aden'),
  CityPreset('الخرطوم', 15.5007, 32.5599, 'Africa/Khartoum'),
  CityPreset('الرباط', 34.0209, -6.8416, 'Africa/Casablanca'),
  CityPreset('الدار البيضاء', 33.5731, -7.5898, 'Africa/Casablanca'),
  CityPreset('تونس', 36.8065, 10.1815, 'Africa/Tunis'),
  CityPreset('الجزائر', 36.7538, 3.0588, 'Africa/Algiers'),
  CityPreset('طرابلس', 32.8872, 13.1913, 'Africa/Tripoli'),
  CityPreset('إسطنبول', 41.0082, 28.9784, 'Europe/Istanbul'),
  CityPreset('لندن', 51.5072, -0.1276, 'Europe/London'),
  CityPreset('باريس', 48.8566, 2.3522, 'Europe/Paris'),
  CityPreset('نيويورك', 40.7128, -74.0060, 'America/New_York'),
];

const List<CalcMethodOption> kCalcMethods = [
  CalcMethodOption('egyptian', 'الهيئة المصرية للمساحة', 5),
  CalcMethodOption('ummAlQura', 'أم القرى', 4),
  CalcMethodOption('muslimWorldLeague', 'رابطة العالم الإسلامي', 3),
  CalcMethodOption('dubai', 'دبي', 16),
  CalcMethodOption('kuwait', 'الكويت', 9),
  CalcMethodOption('qatar', 'قطر', 10),
  CalcMethodOption('karachi', 'جامعة كراتشي', 1),
  CalcMethodOption('northAmerica', 'أمريكا الشمالية (ISNA)', 2),
];

const List<String> kPrayerNames = [
  'الفجر',
  'الشروق',
  'الظهر',
  'العصر',
  'المغرب',
  'العشاء',
];

const List<int> kActualPrayerIndices = [0, 2, 3, 4, 5];
