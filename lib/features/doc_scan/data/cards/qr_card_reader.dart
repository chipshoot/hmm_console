import '../../domain/cards/business_card_draft.dart';
import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';
import 'contact_code_scanner.dart';

/// Reads a card's QR contact code: exact when the card has one.
class QrCardReader implements DocReader<BusinessCardDraft> {
  const QrCardReader(this._scanner);

  final ContactCodeScanner _scanner;

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<BusinessCardDraft?> read(ScanInput input, ReadContext ctx) =>
      _scanner.scan(input);
}
