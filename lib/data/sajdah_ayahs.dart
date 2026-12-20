/// Standard 15 Qur'anic Sajdah (prostration) ayah positions in `"surah:ayah"` format.
const Set<String> kSajdahAyahKeys = {
  '7:206',
  '13:15',
  '16:50',
  '17:109',
  '19:58',
  '22:18',
  '22:77',
  '25:60',
  '27:26',
  '32:15',
  '38:24',
  '41:38',
  '53:62',
  '84:21',
  '96:19',
};

bool isSajdahAyah(int surahId, int ayahNumber) =>
    kSajdahAyahKeys.contains('$surahId:$ayahNumber');
