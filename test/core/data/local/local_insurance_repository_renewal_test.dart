// A renewed policy's link to the term it renewed, and any key a newer build
// writes, must survive this build reading and saving the policy.

import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/hmm_note_input.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/local/local_insurance_repository.dart';
import 'package:hmm_console/core/data/local/local_note_catalog_repository.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/auto_insurance_policy.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/policy_renewal.dart';

void main() {
  late HmmDatabase db;
  late LocalHmmNoteRepository notes;
  late LocalInsuranceRepository repo;

  AutoInsurancePolicy policy({PolicyRenewal? renewal, double premium = 1200}) =>
      AutoInsurancePolicy(
        id: 0,
        automobileId: 1,
        provider: 'Intact',
        policyNumber: 'POL-1',
        effectiveDate: DateTime.utc(2026, 1, 1),
        expiryDate: DateTime.utc(2027, 1, 1),
        premium: premium,
        renewal: renewal,
      );

  Future<Map<String, dynamic>> storedBody(int id) async {
    final n = await notes.getNoteById(id);
    final json = jsonDecode(n!.content!) as Map<String, dynamic>;
    return json['note']['content']['AutoInsurancePolicy']
        as Map<String, dynamic>;
  }

  setUp(() async {
    db = HmmDatabase(NativeDatabase.memory());
    final aid = await db
        .into(db.authors)
        .insert(AuthorsCompanion.insert(accountName: 'insurance-renewal'));
    final author = await (db.select(
      db.authors,
    )..where((a) => a.id.equals(aid))).getSingle();
    notes = LocalHmmNoteRepository(db, () async => author);
    repo = LocalInsuranceRepository(notes, LocalNoteCatalogRepository(db));
  });

  tearDown(() async => db.close());

  test('renewal round-trips', () async {
    final created = await repo.createPolicy(
      1,
      policy(
        renewal: const PolicyRenewal(
          fromUuid: 'u-old',
          reminderMinutes: [43200, 1440],
          timeSensitive: false,
        ),
      ),
    );
    final back = await repo.getPolicyById(1, created.id);
    expect(back.renewal!.fromUuid, 'u-old');
    expect(back.renewal!.reminderMinutes, [43200, 1440]);
    expect(back.renewal!.timeSensitive, false);
  });

  test("noteUuid is the note's uuid", () async {
    final created = await repo.createPolicy(1, policy());
    final note = await notes.getNoteById(created.id);
    expect(created.noteUuid, note!.uuid);
    expect((await repo.getPolicies(1)).single.noteUuid, note.uuid);
  });

  test('no renewal key when unset', () async {
    final created = await repo.createPolicy(1, policy());
    expect((await storedBody(created.id)).containsKey('renewal'), isFalse);
  });

  test('unknown body keys survive an update', () async {
    final created = await repo.createPolicy(1, policy());
    final note = await notes.getNoteById(created.id);
    final json = jsonDecode(note!.content!) as Map<String, dynamic>;
    (json['note']['content']['AutoInsurancePolicy']
        as Map<String, dynamic>)['futureField'] = {
      'a': 1,
    };
    await notes.updateNote(
      created.id,
      HmmNoteUpdate(content: jsonEncode(json)),
    );

    final read = await repo.getPolicyById(1, created.id);
    await repo.updatePolicy(
      1,
      created.id,
      AutoInsurancePolicy(
        id: read.id,
        automobileId: 1,
        provider: read.provider,
        policyNumber: read.policyNumber,
        effectiveDate: read.effectiveDate,
        expiryDate: read.expiryDate,
        premium: 1500,
        extraFields: read.extraFields,
      ),
    );

    final body = await storedBody(created.id);
    expect(body['futureField'], {'a': 1});
    expect(body['premium']['amount'], 1500);
  });

  test('renewal survives a later edit', () async {
    final created = await repo.createPolicy(
      1,
      policy(renewal: const PolicyRenewal(fromUuid: 'u-old')),
    );
    final read = await repo.getPolicyById(1, created.id);
    final edited = read.copyWith(isActive: false);
    await repo.updatePolicy(1, created.id, edited);
    final back = await repo.getPolicyById(1, created.id);
    expect(back.renewal!.fromUuid, 'u-old');
    expect(back.isActive, isFalse);
  });
}
