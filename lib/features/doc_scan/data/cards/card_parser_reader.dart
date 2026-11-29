import '../../domain/cards/business_card_draft.dart';
import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';
import 'card_text_parser.dart';

/// Reads a card from the phone's recognised text, without AI.
class CardParserReader implements DocReader<BusinessCardDraft> {
  const CardParserReader();

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<BusinessCardDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null || text.lines.isEmpty) return null;
    return parseCardText(text.lines);
  }
}
