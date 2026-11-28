import '../../domain/doc_ai_policy.dart';
import '../../domain/document_type.dart';
import '../../domain/profiles/profile_matcher.dart';
import '../../domain/profiles/profile_parser.dart';
import '../../domain/profiles/scan_profile.dart';
import '../../domain/read_context.dart';
import '../../domain/receipts/fuel/fuel_checks.dart';
import '../../domain/receipts/fuel/fuel_receipt_draft.dart';
import '../../domain/receipts/service/receipt_draft.dart';
import '../../domain/scan_input.dart';

/// Replaces the unit price with the one the arithmetic check accepted (a
/// cents-per-litre price becomes dollars per litre).
FuelReceiptDraft withAcceptedUnitPrice(FuelReceiptDraft d) {
  final accepted = fuelChecks(d).acceptedUnitPrice;
  return accepted == null ? d : d.copyWith(unitPrice: accepted);
}

/// Reads a fuel receipt through the store profile that matches its text.
class ProfileFuelReader implements DocReader<FuelReceiptDraft> {
  ProfileFuelReader({ProfileMatcher? matcher, ProfileParser? parser})
    : _matcher = matcher ?? ProfileMatcher(),
      _parser = parser ?? ProfileParser();

  final ProfileMatcher _matcher;
  final ProfileParser _parser;

  @override
  ReaderKind get kind => ReaderKind.onDevice;

  @override
  Future<FuelReceiptDraft?> read(ScanInput input, ReadContext ctx) async {
    final text = await ctx.ocr();
    if (text == null) return null;
    final profile = _matcher.match(text, ctx.profiles, ctx.usage);
    if (profile == null) return null;
    // A draft profile is not trusted yet: with an AI available the AI reads.
    if (profile.status == ProfileStatus.draft &&
        ctx.mode == ReceiptExtractorMode.provider) {
      return null;
    }
    final d = _parser.parse(text, profile);
    return d == null ? null : withAcceptedUnitPrice(d);
  }
}
