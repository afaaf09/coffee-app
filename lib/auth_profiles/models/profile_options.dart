// Shared option lists for the profile and branch forms.
// Each map is: value saved in Firestore -> label shown in the app.
class ProfileOptions {
  static const areas = [
    'Seef', 'Adliya', 'Saar', 'Zallaq', 'Juffair', 'Manama', 'Riffa',
    'Muharraq', 'Budaiya', 'Amwaj', 'Isa Town', 'Hamad Town', 'Sanabis',
  ];

  static const roasts = {'light': 'Light', 'medium': 'Medium', 'dark': 'Dark'};

  static const brewStyles = {
    'espresso': 'Espresso',
    'v60': 'V60 / Pour-over',
    'cold_brew': 'Cold brew',
    'french_press': 'French press',
    'aeropress': 'AeroPress',
    'milk_based': 'Milk-based (latte, flat white)',
  };

  static const wifiTiers = {'basic': 'Basic', 'fast': 'Fast', 'very_fast': 'Very fast'};
  static const outlets = {'none': 'None', 'few': 'A few', 'many': 'Many'};
  static const noiseLevels = {'quiet': 'Quiet', 'moderate': 'Moderate', 'lively': 'Lively'};

  // Order and short labels for the opening-hours editor.
  static const days = {
    'mon': 'Mon', 'tue': 'Tue', 'wed': 'Wed', 'thu': 'Thu',
    'fri': 'Fri', 'sat': 'Sat', 'sun': 'Sun',
  };

  static Map<String, dynamic> defaultHours() => {
        for (final d in days.keys) d: {'open': '07:00', 'close': '23:00', 'closed': false},
      };

  static String label(Map<String, String> options, String value) =>
      options[value] ?? (value.isEmpty ? 'Not set' : value);
}
