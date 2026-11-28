import '../domain/doc_ai_policy.dart';
import '../domain/document_type.dart';
import '../domain/read_context.dart';
import '../domain/receipts/service/receipt_draft.dart';
import '../domain/receipts/service/receipt_extractor.dart';
import '../domain/scan_input.dart';

/// Adapts a [ReceiptExtractor] to a [DocReader]. Exceptions propagate.
final class ExtractorReader implements DocReader<ReceiptDraft> {
  const ExtractorReader(this.extractor, this.kind);

  final ReceiptExtractor extractor;

  @override
  final ReaderKind kind;

  @override
  Future<ReceiptDraft?> read(ScanInput input, ReadContext ctx) async {
    final draft = await extractor.extract(input);
    return draft.isEmpty ? null : draft;
  }
}
