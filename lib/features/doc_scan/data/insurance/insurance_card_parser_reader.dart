import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/insurance/insurance_card_draft.dart';
import '../../domain/read_context.dart';
import '../../domain/scan_input.dart';
import 'insurance_card_parser.dart';

/// Reads a pink slip from the phone's recognised text, without AI.
class InsuranceCardParserReader implements DocReader<InsuranceCardDraft> {
  const InsuranceCardParserReader();

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<InsuranceCardDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null || text.lines.isEmpty) return null;
    return parseInsuranceCardText(text.lines);
  }
}
