import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/fuel_learning_service.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/ai_profile_block.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/profile_learner.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile_repository.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/fuel/fuel_saved_values.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';

import '../fixtures/fuel_ocr_fixtures.dart';

class _FakeRepo implements ScanProfileRepository {
  final Map<String, ScanProfile> store = {};
  int upserts = 0;
  @override
  Future<List<ScanProfile>> forDocType(String docType) async =>
      store.values.where((p) => p.docType == docType).toList();
  @override
  Stream<List<ScanProfile>> watch(String docType) => const Stream.empty();
  @override
  Future<void> upsert(ScanProfile profile) async {
    upserts++;
    store[profile.id] = profile;
  }

  @override
  Future<void> delete(String id) async => store.remove(id);
}

class _FakeUsage implements ProfileUsageStore {
  final Map<String, ProfileUsage> map = {};
  final List<String> scans = [];
  final List<bool> passed = [];
  final List<String> replays = [];
  @override
  Future<Map<String, ProfileUsage>> all() async => Map.of(map);
  @override
  Future<void> recordScan(String id, {required bool passed}) async {
    scans.add(id);
    this.passed.add(passed);
  }

  @override
  Future<void> recordReplayMatch(String id) async => replays.add(id);
  @override
  Future<void> forget(String id) async => map.remove(id);
}

void main() {
  late _FakeRepo repo;
  late _FakeUsage usage;
  late FuelLearningService svc;

  setUp(() {
    repo = _FakeRepo();
    usage = _FakeUsage();
    svc = FuelLearningService(
      repo,
      usage,
      learner: ProfileLearner(newId: () => 'new-id'),
    );
  });

  const aiBlock = AiProfileBlock(
    name: 'Costco',
    keywords: ['COSTCO WHOLESALE'],
    labels: {
      FuelField.volume: ['LITRES'],
      FuelField.total: ['TOTAL'],
    },
  );

  const aiDraft = FuelReceiptDraft(
    source: DraftSource.provider,
    volume: 45.123,
    unitPrice: 1.599,
    subtotal: 72.15,
    total: 70.95,
    aiProfile: aiBlock,
  );

  test('ScanEmpty → null memo, no writes', () async {
    final memo = await svc.afterScan(const ScanEmpty<FuelReceiptDraft>());
    expect(memo, isNull);
    expect(repo.upserts, 0);
    expect(usage.scans, isEmpty);
  });

  test('ScanEmpty with OCR → memo with that OCR and an empty draft', () async {
    final memo = await svc.afterScan(
      const ScanEmpty<FuelReceiptDraft>(ocr: costcoLike),
    );
    expect(memo, isNotNull);
    expect(memo!.ocr, same(costcoLike));
    expect(memo.profile, isNull);
    expect(memo.draft.isEmpty, isTrue);
    expect(memo.checked, isFalse);
    expect(memo.aiAgreed, isFalse);
    expect(repo.upserts, 0);
    expect(usage.scans, isEmpty);

    // Save then learns an on-device profile from the scan's OCR.
    await svc.afterSave(
      memo,
      FuelSavedValues(
        values: {FuelField.volume: 45.123, FuelField.total: 70.95},
      ),
    );
    expect(repo.upserts, 1);
    expect(repo.store['new-id']!.origin, ProfileOrigin.device);
  });

  test('AI keywords not on the receipt are dropped', () async {
    final memo = await svc.afterScan(
      ScanChecked<FuelReceiptDraft>(
        draft: aiDraft.copyWith(
          aiProfile: const AiProfileBlock(
            name: 'Costco',
            keywords: ['COSTCO WHOLESALE', 'NOT ON RECEIPT'],
            labels: {
              FuelField.total: ['TOTAL'],
            },
          ),
        ),
        via: ReaderKind.ai,
        ocr: costcoLike,
      ),
    );
    expect(repo.upserts, 1);
    expect(repo.store['new-id']!.matchKeywords, ['COSTCO WHOLESALE']);
    expect(memo!.profile!.id, 'new-id');
  });

  test('AI keywords all absent from the receipt → no profile', () async {
    final memo = await svc.afterScan(
      ScanChecked<FuelReceiptDraft>(
        draft: aiDraft.copyWith(
          aiProfile: const AiProfileBlock(
            name: 'Costco',
            keywords: ['COSTKO WHOLESAIL', 'NOT ON RECEIPT'],
            labels: {
              FuelField.total: ['TOTAL'],
            },
          ),
        ),
        via: ReaderKind.ai,
        ocr: costcoLike,
      ),
    );
    expect(repo.upserts, 0);
    expect(memo!.profile, isNull);
    expect(memo.ocr, same(costcoLike));
  });

  test(
    'trusted profile checked → recordScan(passed true), no upsert',
    () async {
      final trusted = costcoLikeProfile.copyWith(status: ProfileStatus.trusted);
      final memo = await svc.afterScan(
        ScanChecked<FuelReceiptDraft>(
          draft: const FuelReceiptDraft(
            source: DraftSource.profile,
            profileId: 'p-costco',
            total: 70.95,
          ),
          via: ReaderKind.onDevice,
          profile: trusted,
          ocr: costcoLike,
        ),
      );
      expect(usage.scans, ['p-costco']);
      expect(usage.passed, [true]);
      expect(repo.upserts, 0);
      expect(memo!.checked, isTrue);
      expect(memo.profile!.id, 'p-costco');
    },
  );

  test(
    'trusted profile unchecked with failStreak 2 → demoted upsert',
    () async {
      final trusted = costcoLikeProfile.copyWith(status: ProfileStatus.trusted);
      usage.map['p-costco'] = const ProfileUsage(failStreak: 2);
      final memo = await svc.afterScan(
        ScanUnchecked<FuelReceiptDraft>(
          bestPartial: const FuelReceiptDraft(
            source: DraftSource.profile,
            profileId: 'p-costco',
            total: 70.95,
          ),
          problems: const ['x'],
          profile: trusted,
          ocr: costcoLike,
        ),
      );
      expect(usage.passed, [false]);
      expect(repo.upserts, 1);
      expect(repo.store['p-costco']!.status, ProfileStatus.draft);
      expect(memo!.checked, isFalse);
      expect(memo.profile!.status, ProfileStatus.draft);
    },
  );

  test(
    'trusted profile failed but AI won (profileId merged) → fail, demoted',
    () async {
      final trusted = costcoLikeProfile.copyWith(status: ProfileStatus.trusted);
      usage.map['p-costco'] = const ProfileUsage(failStreak: 2);
      await svc.afterScan(
        ScanChecked<FuelReceiptDraft>(
          draft: aiDraft.copyWith(profileId: 'p-costco'),
          via: ReaderKind.ai,
          profile: trusted,
          ocr: costcoLike,
        ),
      );
      expect(usage.passed, [false]);
      expect(repo.upserts, 1);
      expect(repo.store['p-costco']!.status, ProfileStatus.draft);
    },
  );

  test('trusted profile unchecked with failStreak 1 → no demotion', () async {
    final trusted = costcoLikeProfile.copyWith(status: ProfileStatus.trusted);
    usage.map['p-costco'] = const ProfileUsage(failStreak: 1);
    await svc.afterScan(
      ScanUnchecked<FuelReceiptDraft>(
        bestPartial: const FuelReceiptDraft(
          source: DraftSource.profile,
          profileId: 'p-costco',
        ),
        problems: const ['x'],
        profile: trusted,
        ocr: costcoLike,
      ),
    );
    expect(usage.passed, [false]);
    expect(repo.upserts, 0);
  });

  test(
    'AI with no profile and OCR → draft ai profile upserted, memo.profile set',
    () async {
      final memo = await svc.afterScan(
        const ScanChecked<FuelReceiptDraft>(
          draft: aiDraft,
          via: ReaderKind.ai,
          ocr: costcoLike,
        ),
      );
      expect(repo.upserts, 1);
      expect(repo.store['new-id']!.origin, ProfileOrigin.ai);
      expect(repo.store['new-id']!.status, ProfileStatus.draft);
      expect(memo!.profile!.id, 'new-id');
      expect(memo.ocr, same(costcoLike));
      expect(memo.checked, isTrue);
    },
  );

  test('AI with no profile and PDF (ocr null) → nothing created', () async {
    final memo = await svc.afterScan(
      const ScanChecked<FuelReceiptDraft>(draft: aiDraft, via: ReaderKind.ai),
    );
    expect(repo.upserts, 0);
    expect(memo!.profile, isNull);
    expect(memo.ocr, isNull);
  });

  test(
    'provider draft profile: agreeing rules kept, others replaced from AI block',
    () async {
      final ai = aiDraft.copyWith(
        total: 99.0,
        aiProfile: const AiProfileBlock(
          labels: {
            FuelField.total: ['GRAND TOTAL'],
            FuelField.volume: ['SOMETHING ELSE'],
          },
        ),
      );
      final memo = await svc.afterScan(
        ScanChecked<FuelReceiptDraft>(
          draft: ai,
          via: ReaderKind.ai,
          profile: costcoLikeProfile,
          ocr: costcoLike,
        ),
      );
      expect(repo.upserts, 1);
      final p = repo.store['p-costco']!;
      expect(p.fields[FuelField.total]!.labels, ['GRAND TOTAL']);
      expect(p.fields[FuelField.total]!.valueType, ValueType.money);
      expect(p.fields[FuelField.volume]!.labels, ['LITRES']);
      expect(memo!.aiAgreed, isFalse);
      expect(memo.profile!.id, 'p-costco');
    },
  );

  test(
    'provider draft profile fully agreeing → no upsert, aiAgreed true',
    () async {
      final memo = await svc.afterScan(
        ScanChecked<FuelReceiptDraft>(
          draft: aiDraft,
          via: ReaderKind.ai,
          profile: costcoLikeProfile,
          ocr: costcoLike,
        ),
      );
      expect(repo.upserts, 0);
      expect(memo!.aiAgreed, isTrue);
    },
  );

  test(
    'afterSave: replay match with aiAgreed → trusted upsert + recordReplayMatch',
    () async {
      final memo = FuelScanMemo(
        ocr: costcoLike,
        profile: costcoLikeProfile,
        draft: aiDraft,
        checked: true,
        aiAgreed: true,
      );
      await svc.afterSave(
        memo,
        FuelSavedValues(
          values: {
            FuelField.volume: 45.123,
            FuelField.unitPrice: 1.599,
            FuelField.subtotal: 72.15,
            FuelField.total: 70.95,
            FuelField.receiptNumber: '000456',
          },
          grade: 'Regular',
        ),
      );
      expect(usage.replays, ['p-costco']);
      expect(repo.upserts, 1);
      expect(repo.store['p-costco']!.status, ProfileStatus.trusted);
    },
  );

  test('afterSave: no profile → fromSave device profile upserted', () async {
    final memo = FuelScanMemo(
      ocr: costcoLike,
      draft: const FuelReceiptDraft(source: DraftSource.onDeviceParser),
      checked: false,
      aiAgreed: false,
    );
    await svc.afterSave(
      memo,
      FuelSavedValues(
        values: {FuelField.volume: 45.123, FuelField.total: 70.95},
      ),
    );
    expect(repo.upserts, 1);
    expect(repo.store['new-id']!.origin, ProfileOrigin.device);
  });

  test('afterSave: ocr null → no writes', () async {
    final memo = FuelScanMemo(
      ocr: null,
      profile: costcoLikeProfile,
      draft: aiDraft,
      checked: true,
      aiAgreed: true,
    );
    await svc.afterSave(
      memo,
      FuelSavedValues(values: {FuelField.total: 70.95}),
    );
    expect(repo.upserts, 0);
    expect(usage.replays, isEmpty);
  });
}
