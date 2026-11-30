import '../../data/ids/licence_barcode_scanner.dart';
import '../../data/ids/licence_parser.dart';
import '../doc_ai_policy.dart';
import '../document_type.dart';
import '../page_plan.dart';
import '../read_context.dart';

/// What a licence scan read: the number (from the barcode on the back, or
/// the front's text), class, province and dates (from the front's text).
final class LicenceDraft implements DocDraft {
  const LicenceDraft({
    this.number,
    this.licenceClass,
    this.jurisdiction,
    this.issuedDate,
    this.expiryDate,
    this.rawText,
    this.draftSource = DraftSource.onDeviceParser,
  });

  final String? number;
  final String? licenceClass;
  final String? jurisdiction;
  final DateTime? issuedDate;
  final DateTime? expiryDate;

  @override
  final String? rawText;

  @override
  final DraftSource draftSource;

  @override
  bool get isEmpty =>
      number == null &&
      licenceClass == null &&
      jurisdiction == null &&
      issuedDate == null &&
      expiryDate == null;
}

/// A driver's licence: sensitive photos, read on the phone only, never AI.
final class DriverLicenceType implements DocumentType<LicenceDraft> {
  const DriverLicenceType([
    this._barcodes = const MlKitLicenceBarcodeScanner(),
  ]);

  final LicenceBarcodeScanner _barcodes;

  @override
  String get id => 'driverLicence';

  @override
  PagePlan get pagePlan =>
      const PagePlan(minPages: 1, maxPages: 2, pageLabels: ['front', 'back']);

  @override
  bool get sensitiveImages => true;

  @override
  DocAiPolicy get aiPolicy => DocAiPolicy.never;

  /// The barcode first: its number is exact, so it outranks the text's.
  @override
  List<DocReader<LicenceDraft>> readers(ReadContext ctx) => [
    LicenceBarcodeReader(_barcodes),
    const LicenceTextReader(),
  ];

  @override
  CheckResult check(LicenceDraft draft) => const CheckResult.passed();

  @override
  LicenceDraft merge(LicenceDraft primary, LicenceDraft fallback) =>
      LicenceDraft(
        number: primary.number ?? fallback.number,
        licenceClass: primary.licenceClass ?? fallback.licenceClass,
        jurisdiction: primary.jurisdiction ?? fallback.jurisdiction,
        issuedDate: primary.issuedDate ?? fallback.issuedDate,
        expiryDate: primary.expiryDate ?? fallback.expiryDate,
        rawText: primary.rawText ?? fallback.rawText,
        draftSource: primary.draftSource,
      );
}
