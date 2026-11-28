import '../domain/doc_ai_policy.dart';
import '../domain/ocr_text.dart';
import '../domain/profiles/ai_profile_block.dart';
import '../domain/profiles/profile_learner.dart';
import '../domain/profiles/profile_parser.dart';
import '../domain/profiles/scan_profile.dart';
import '../domain/profiles/scan_profile_repository.dart';
import '../domain/receipts/fuel/fuel_receipt_draft.dart';
import '../domain/receipts/fuel/fuel_saved_values.dart';
import '../domain/scan_outcome.dart';

/// What one fuel scan leaves for save-time learning.
final class FuelScanMemo {
  const FuelScanMemo({
    required this.ocr,
    this.profile,
    required this.draft,
    required this.checked,
    required this.aiAgreed,
  });

  final OcrText? ocr;
  final ScanProfile? profile;
  final FuelReceiptDraft draft;
  final bool checked;
  final bool aiAgreed;
}

/// Profile learning around a fuel scan (spec §6.6). Only learning events write
/// the profile repository; counters go to the usage store.
final class FuelLearningService {
  FuelLearningService(
    this._repo,
    this._usage, {
    ProfileLearner? learner,
    ProfileParser? parser,
  }) : _learner = learner ?? ProfileLearner(),
       _parser = parser ?? ProfileParser();

  final ScanProfileRepository _repo;
  final ProfileUsageStore _usage;
  final ProfileLearner _learner;
  final ProfileParser _parser;

  static const _docType = 'fuelReceipt';

  Future<FuelScanMemo?> afterScan(ScanOutcome<FuelReceiptDraft> o) async {
    final FuelReceiptDraft draft;
    final bool checked;
    final ScanProfile? matched;
    switch (o) {
      case ScanEmpty(:final ocr):
        // Nothing was read, but the recognised text still lets Save learn an
        // on-device profile (spec §6.6 step 4). A PDF has no text: no memo.
        if (ocr == null) return null;
        return FuelScanMemo(
          ocr: ocr,
          draft: const FuelReceiptDraft(source: DraftSource.onDeviceParser),
          checked: false,
          aiAgreed: false,
        );
      case ScanChecked(draft: final d, :final profile):
        draft = d;
        checked = true;
        matched = profile;
      case ScanUnchecked(:final bestPartial, :final profile):
        draft = bestPartial;
        checked = false;
        matched = profile;
    }
    final ocr = o.ocr;
    var profile = matched;
    var aiAgreed = false;

    final id = draft.profileId;
    if (id != null) {
      profile = matched?.id == id ? matched : await _find(id) ?? matched;
      final before = (await _usage.all())[id] ?? const ProfileUsage.none();
      // The merged draft's source is the winning reader's: the profile passed
      // only when its own reading won.
      final passed = checked && draft.source == DraftSource.profile;
      await _usage.recordScan(id, passed: passed);
      if (!passed && profile != null) {
        final u = _learner.afterFailedCheck(profile, before);
        profile = u.profile;
        if (u.definitionChanged) await _repo.upsert(u.profile);
      }
    } else if (matched != null &&
        matched.status == ProfileStatus.draft &&
        draft.source == DraftSource.provider &&
        ocr != null) {
      final cmp = _compare(ocr, matched, draft);
      aiAgreed = cmp.agreed;
      var fields = matched.fields;
      final labels = draft.aiProfile?.labels ?? const {};
      var changed = false;
      for (final f in cmp.disagree) {
        final l = labels[f];
        if (l == null || l.isEmpty) continue;
        fields = {
          ...fields,
          f: FieldRule(labels: l, valueType: fuelValueTypeOf(f)),
        };
        changed = true;
      }
      if (changed) {
        profile = matched.copyWith(fields: fields);
        await _repo.upsert(profile);
      }
    } else if (matched == null &&
        ocr != null &&
        draft.aiProfile != null &&
        !draft.aiProfile!.isEmpty) {
      // Only keywords printed on this receipt can ever match it again; a
      // profile without one would never match and only fill the cap.
      final block = draft.aiProfile!;
      final hay = ocr.normalized;
      final keywords = [
        for (final k in block.keywords)
          if (k.trim().isNotEmpty &&
              hay.contains(
                k.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase(),
              ))
            k,
      ];
      if (keywords.isNotEmpty) {
        final created = _learner.fromAi(
          ocr,
          AiProfileBlock(
            name: block.name,
            keywords: keywords,
            labels: block.labels,
            priceInCents: block.priceInCents,
            discountLabels: block.discountLabels,
          ),
        );
        await _repo.upsert(created);
        profile = created;
        aiAgreed = _compare(ocr, created, draft).agreed;
      }
    }

    return FuelScanMemo(
      ocr: ocr,
      profile: profile,
      draft: draft,
      checked: checked,
      aiAgreed: aiAgreed,
    );
  }

  Future<void> afterSave(FuelScanMemo memo, FuelSavedValues saved) async {
    final ocr = memo.ocr;
    if (ocr == null) return;
    final profile = memo.profile;
    if (profile != null) {
      final usage =
          (await _usage.all())[profile.id] ?? const ProfileUsage.none();
      final u = _learner.afterSave(
        profile,
        ocr,
        saved,
        aiAgreed: memo.aiAgreed,
        usage: usage,
      );
      if (u.definitionChanged) await _repo.upsert(u.profile);
      if (u.replayMatched) await _usage.recordReplayMatch(profile.id);
      return;
    }
    final created = _learner.fromSave(ocr, saved);
    if (created != null) await _repo.upsert(created);
  }

  Future<ScanProfile?> _find(String id) async {
    for (final p in await _repo.forDocType(_docType)) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Replays [profile] on [ocr] and compares each ruled field with the AI
  /// draft (grade is mapped by the owner, so it is not compared).
  ({bool agreed, List<FuelField> disagree}) _compare(
    OcrText ocr,
    ScanProfile profile,
    FuelReceiptDraft ai,
  ) {
    final replay = _parser.parse(ocr, profile);
    final disagree = <FuelField>[];
    var compared = 0;
    for (final f in profile.fields.keys) {
      if (f == FuelField.grade) continue;
      final want = _value(ai, f);
      if (want == null) continue;
      compared++;
      final got = replay == null ? null : _value(replay, f);
      if (!fuelValuesAgree(f, got, want)) disagree.add(f);
    }
    return (agreed: compared > 0 && disagree.isEmpty, disagree: disagree);
  }

  Object? _value(FuelReceiptDraft d, FuelField f) => switch (f) {
    FuelField.stationName => d.stationName,
    FuelField.stationAddress => d.stationAddress,
    FuelField.date => d.date,
    FuelField.volume => d.volume,
    FuelField.unitPrice => d.unitPrice,
    FuelField.subtotal => d.subtotal,
    FuelField.total => d.total,
    FuelField.grade => d.grade,
    FuelField.receiptNumber => d.receiptNumber,
  };
}
