import '../domain/doc_ai_policy.dart';
import '../domain/document_type.dart';
import '../domain/read_context.dart';
import '../domain/receipts/service/receipt_draft.dart';
import '../domain/scan_input.dart';
import 'receipt_text_parser.dart';

/// Reads a service receipt from the phone's recognised text (shared with
/// every other reader in the scan, so the photo is read once).
final class GeneralServiceParserReader implements DocReader<ReceiptDraft> {
  const GeneralServiceParserReader();

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<ReceiptDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null) return null;
    final draft = const ReceiptTextParser().parse(text.lines.join('\n'));
    return draft.isEmpty ? null : draft;
  }
}
