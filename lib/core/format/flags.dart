const _special = {'EUR': '🇪🇺', 'XDR': '🌐', 'UZS': '🇺🇿'};
const _unknown = '🏳️';
const _regionalA = 0x1F1E6;
const _letterA = 65;

/// Valyuta kodidan bayroq emojisini yasaydi (USD -> 🇺🇸).
String flagOf(String code) {
  final upper = code.toUpperCase();
  final special = _special[upper];
  if (special != null) return special;
  if (upper.length < 2) return _unknown;
  final letters = upper.substring(0, 2).codeUnits;
  if (letters.any((c) => c < _letterA || c > _letterA + 25)) return _unknown;
  return String.fromCharCodes(letters.map((c) => _regionalA + c - _letterA));
}
