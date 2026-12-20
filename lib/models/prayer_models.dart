class CityPreset {
  final String name;
  final double lat;
  final double lng;
  final String timezone;

  const CityPreset(this.name, this.lat, this.lng, this.timezone);
}

class PrayerEntry {
  final int index; // 0=Fajr, 1=Sunrise, 2=Dhuhr, 3=Asr, 4=Maghrib, 5=Isha
  final String name;
  final DateTime time;

  const PrayerEntry({
    required this.index,
    required this.name,
    required this.time,
  });

  bool get isPrayer => index != 1;
  bool get isNight => index == 0 || index == 4 || index == 5;
}

class CalcMethodOption {
  final String key;
  final String label;
  final int aladhanId;

  const CalcMethodOption(this.key, this.label, this.aladhanId);
}
