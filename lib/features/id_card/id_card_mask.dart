/// An ID number with all but its last three letters or digits hidden;
/// separators (dashes, spaces) stay so the shape is recognisable:
/// `•••••••890`, `•••••-•••••-••234`.
String maskIdNumber(String number) {
  final isChar = RegExp(r'[A-Za-z0-9]');
  final total = isChar.allMatches(number).length;
  if (total <= 3) return number;
  var seen = 0;
  final out = StringBuffer();
  for (final ch in number.split('')) {
    if (isChar.hasMatch(ch)) {
      seen++;
      out.write(seen <= total - 3 ? '•' : ch);
    } else {
      out.write(ch);
    }
  }
  return out.toString();
}
