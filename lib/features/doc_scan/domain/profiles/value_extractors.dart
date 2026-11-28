import 'scan_profile.dart';

/// Fixed value extractors; the only code that turns text into values.
abstract final class ValueExtractors {
  static final _money = RegExp(
    r'(?<![\d.,])([-−])?\s?\$?\s?([-−])?(\d{1,3}(?:,\d{3})+|\d+)\.(\d{2})(?!\d)',
  );
  static final _volume = RegExp(r'(?<![\d.,])(\d+)\.(\d{2,3})(?!\d)');
  static final _unitPrice = RegExp(
    r'(?<![\d.,])(\d+\.\d{3}(?!\d)|\d+\.\d(?!\d)\s*(?:¢|C/L))',
    caseSensitive: false,
  );
  static final _integer = RegExp(r'\d{3,}');

  static const _months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC', //
  ];
  static final _time = RegExp(r'(?<!\d)(\d{1,2}):(\d{2})(?!\d)');

  /// First match, except money (the last). [label] is used only by text.
  static Object? extract(ValueType type, String line, {String? label}) =>
      switch (type) {
        ValueType.money => _moneyOf(line),
        ValueType.volume => _double(_volume.firstMatch(line)?.group(0)),
        ValueType.unitPrice => _unitPriceOf(line),
        ValueType.date => _dateOf(line),
        ValueType.text => _textOf(line, label),
        ValueType.integer => _integer.firstMatch(line)?.group(0),
      };

  static double? _double(String? s) => s == null ? null : double.tryParse(s);

  static double? _moneyOf(String line) {
    final ms = _money.allMatches(line);
    if (ms.isEmpty) return null;
    final m = ms.last;
    final v = double.parse('${m.group(3)!.replaceAll(',', '')}.${m.group(4)}');
    return (m.group(1) != null || m.group(2) != null) ? -v : v;
  }

  static double? _unitPriceOf(String line) {
    final m = _unitPrice.firstMatch(line);
    if (m == null) return null;
    return double.tryParse(
      RegExp(r'\d+\.\d+').firstMatch(m.group(1)!)!.group(0)!,
    );
  }

  static String? _textOf(String line, String? label) {
    var s = line;
    if (label != null && label.isNotEmpty) {
      s = s.replaceFirst(
        RegExp(RegExp.escape(label), caseSensitive: false),
        '',
      );
    }
    s = s.trim();
    return s.isEmpty ? null : s;
  }

  static DateTime? _dateOf(String line) {
    final d = _datePart(line);
    if (d == null) return null;
    final t = _time.firstMatch(line);
    if (t == null) return d;
    final h = int.parse(t.group(1)!);
    final mi = int.parse(t.group(2)!);
    if (h > 23 || mi > 59) return d;
    return DateTime(d.year, d.month, d.day, h, mi);
  }

  static DateTime? _make(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final r = DateTime(y, m, d);
    return r.month == m && r.day == d ? r : null;
  }

  static int? _month(String s) {
    final i = _months.indexOf(s.toUpperCase().substring(0, 3));
    return i < 0 ? null : i + 1;
  }

  static DateTime? _datePart(String line) {
    var m = RegExp(
      r'(?<!\d)(\d{4})[-/](\d{1,2})[-/](\d{1,2})(?!\d)',
    ).firstMatch(line);
    if (m != null) {
      final r = _make(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
      if (r != null) return r;
    }
    m = RegExp(
      r'(?<!\d)(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})(?!\d)',
    ).firstMatch(line);
    if (m != null) {
      final a = int.parse(m[1]!);
      final b = int.parse(m[2]!);
      var y = int.parse(m[3]!);
      if (m[3]!.length == 2) y += 2000;
      final r = a > 12 ? _make(y, b, a) : _make(y, a, b);
      if (r != null) return r;
    }
    m = RegExp(
      r'(?<!\d)(\d{1,2})-([A-Za-z]{3})[A-Za-z]*-(\d{4})(?!\d)',
    ).firstMatch(line);
    if (m != null) {
      final mo = _month(m[2]!);
      if (mo != null) {
        final r = _make(int.parse(m[3]!), mo, int.parse(m[1]!));
        if (r != null) return r;
      }
    }
    m = RegExp(
      r'([A-Za-z]{3})[A-Za-z]*\.?\s+(\d{1,2}),?\s+(\d{4})(?!\d)',
    ).firstMatch(line);
    if (m != null) {
      final mo = _month(m[1]!);
      if (mo != null) return _make(int.parse(m[3]!), mo, int.parse(m[2]!));
    }
    return null;
  }
}
