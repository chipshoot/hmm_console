import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/ids/driver_licence_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';
import 'card_text.dart';

/// Ontario prints the number as `A1234-56789-01234`.
String _printed(String letter, String a, String b, String c) =>
    '$letter$a-$b-$c';

/// The licence number from a barcode value: `*`, spaces and dashes are
/// dropped and letters upper-cased; 1 letter + 14 digits gives the printed
/// form, anything else null.
String? licenceNumberFromBarcode(String raw) {
  final s = raw.replaceAll(RegExp(r'[*\s-]'), '').toUpperCase();
  final m = RegExp(r'^([A-Z])(\d{4})(\d{5})(\d{5})$').firstMatch(s);
  if (m == null) return null;
  return _printed(m[1]!, m[2]!, m[3]!, m[4]!);
}

final _number = RegExp(
  r'(?<![A-Z0-9])([A-Z])\s*(\d{4})\s*-?\s*(\d{5})\s*-?\s*(\d{5})(?!\d)',
);
final _classLabel = RegExp(r'\b(CLASS|CAT[ÉE]GORIE)\b', caseSensitive: false);
final _classCode = RegExp(r'^[A-GM](?:Z|[12])?$');

/// The first word in [s] that is a licence class (`G`, `G2`, `M1`, `AZ`).
String? _classIn(String s) {
  for (final w in s.toUpperCase().split(RegExp(r'[^A-Z0-9]+'))) {
    if (_classCode.hasMatch(w)) return w;
  }
  return null;
}

/// Reads a licence from the phone's recognised text (the front): number,
/// class, issue and expiry dates, province. Null when nothing was read.
LicenceDraft? parseLicenceText(List<String> rawLines) {
  final lines = [
    for (final l in rawLines)
      if (l.trim().isNotEmpty) l.trim(),
  ];
  if (lines.isEmpty) return null;
  final text = lines.join('\n');

  String? number;
  for (final l in lines) {
    final m = _number.firstMatch(l.toUpperCase());
    if (m != null) {
      number = _printed(m[1]!, m[2]!, m[3]!, m[4]!);
      break;
    }
  }

  String? licenceClass;
  for (var i = 0; i < lines.length && licenceClass == null; i++) {
    final labels = _classLabel.allMatches(lines[i]).toList();
    if (labels.isEmpty) continue;
    licenceClass = _classIn(lines[i].substring(labels.last.end));
    if (licenceClass == null && i + 1 < lines.length) {
      final next = lines[i + 1].split(RegExp(r'\s+')).first;
      if (_classCode.hasMatch(next.toUpperCase())) {
        licenceClass = next.toUpperCase();
      }
    }
  }

  final labelled = labelledCardDates(lines);
  final dates = cardDatesByOrder(
    text,
    issued: labelled.issued,
    expiry: labelled.expiry,
  );

  final draft = LicenceDraft(
    number: number,
    licenceClass: licenceClass,
    jurisdiction: cardProvince(text),
    issuedDate: dates.issued,
    expiryDate: dates.expiry,
    rawText: text,
  );
  return draft.isEmpty ? null : draft;
}

/// Reads the licence's printed text. Never AI.
class LicenceTextReader implements DocReader<LicenceDraft> {
  const LicenceTextReader();

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<LicenceDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null || text.lines.isEmpty) return null;
    return parseLicenceText(text.lines);
  }
}
