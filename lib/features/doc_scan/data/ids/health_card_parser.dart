import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/ids/health_card_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';
import 'card_text.dart';

// Ontario first: a 10-digit health number printed 4-3-3 (spaces or dashes),
// often followed by a 1–2 letter version code; "ISS/DÉL" and "EXP" dates.
final _number = RegExp(
  r'(?<!\d)(\d{4})\s*-?\s*(\d{3})\s*-?\s*(\d{3})(?!\s*-?\s*\d)'
  r'(?:\s*-?\s*([A-Z]{1,2})(?![A-Za-z]))?',
);

/// Reads a health card from the phone's recognised text; null when nothing
/// card-like was found.
HealthCardDraft? parseHealthCardText(List<String> rawLines) {
  final lines = [
    for (final l in rawLines)
      if (l.trim().isNotEmpty) l.trim(),
  ];
  if (lines.isEmpty) return null;
  final text = lines.join('\n');

  String? number, version;
  for (final l in lines) {
    final m = _number.firstMatch(l);
    if (m == null) continue;
    number = '${m[1]}${m[2]}${m[3]}';
    version = m[4];
    break;
  }

  final labelled = labelledCardDates(lines);
  // The text reader often returns labels and dates as separate blocks in a
  // different order, so fall back to their order in time.
  final dates = cardDatesByOrder(
    text,
    issued: labelled.issued,
    expiry: labelled.expiry,
  );
  final issued = dates.issued;
  final expiry = dates.expiry;
  final province = cardProvince(text);

  final draft = HealthCardDraft(
    number: number,
    versionCode: version,
    issuedDate: issued,
    expiryDate: expiry,
    province: province,
    rawText: text,
  );
  return draft.isEmpty ? null : draft;
}

/// Reads a health card from the phone's recognised text. Never AI.
class HealthCardParserReader implements DocReader<HealthCardDraft> {
  const HealthCardParserReader();

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<HealthCardDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null || text.lines.isEmpty) return null;
    return parseHealthCardText(text.lines);
  }
}
