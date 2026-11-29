// A renewed insurance term's calendar entry starts with the reminder
// settings the old term's entry had; those settings never overwrite an
// entry that already exists.

import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/local/local_note_catalog_repository.dart';
import 'package:hmm_console/features/calendar/contract/dated_note.dart';
import 'package:hmm_console/features/calendar/data/local_calendar_repository.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/linked/linked_dates_matcher.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

Future<LocalCalendarRepository> _make() async {
  final db = HmmDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final authorId = await db
      .into(db.authors)
      .insert(AuthorsCompanion.insert(accountName: 'tester'));
  final author = await (db.select(
    db.authors,
  )..where((a) => a.id.equals(authorId))).getSingle();
  return LocalCalendarRepository(
    LocalHmmNoteRepository(db, () async => author),
    LocalNoteCatalogRepository(db),
  );
}

final _en = lookupAppLocalizations(const Locale('en'));
const _subs = {'insurance'};

DatedItem _policy({List<Reminder>? reminders, bool? timeSensitive}) =>
    DatedItem(
      key: 'insurance:u-new:expiry',
      kind: LinkedKind.insuranceExpiry,
      args: const {'vehicle': 'Honda Civic'},
      date: const AllDay(2028, 1, 15),
      owner: const EventOwner(subsystem: 'insurance', noteUuid: 'u-new'),
      initialReminders: reminders,
      initialTimeSensitive: timeSensitive,
    );

void main() {
  test('a new entry starts with the carried reminder settings', () async {
    final repo = await _make();
    await LinkedDatesMatcher(repo, l: _en).apply(
      wanted: [
        _policy(
          reminders: const [Reminder(minutesBefore: 1440)],
          timeSensitive: false,
        ),
      ],
      subsystems: _subs,
    );
    final e = (await repo.getEvent(linkedEventId('insurance:u-new:expiry')))!;
    expect(e.reminders, const [Reminder(minutesBefore: 1440)]);
    expect(e.timeSensitive, isFalse);
  });

  test('an existing entry keeps the reminders the user set', () async {
    final repo = await _make();
    final matcher = LinkedDatesMatcher(repo, l: _en);
    await matcher.apply(wanted: [_policy()], subsystems: _subs);
    final id = linkedEventId('insurance:u-new:expiry');
    final e = (await repo.getEvent(id))!;
    await repo.saveEvent(
      e.copyWith(reminders: const [Reminder(minutesBefore: 10080)]),
    );

    await matcher.apply(
      wanted: [
        _policy(
          reminders: const [Reminder(minutesBefore: 1440)],
          timeSensitive: false,
        ),
      ],
      subsystems: _subs,
    );
    final after = (await repo.getEvent(id))!;
    expect(after.reminders, const [Reminder(minutesBefore: 10080)]);
    expect(after.timeSensitive, isTrue);
  });

  test('without carried settings the defaults apply', () async {
    final repo = await _make();
    await LinkedDatesMatcher(
      repo,
      l: _en,
    ).apply(wanted: [_policy()], subsystems: _subs);
    final e = (await repo.getEvent(linkedEventId('insurance:u-new:expiry')))!;
    expect(e.reminders, defaultLinkedReminders(LinkedKind.insuranceExpiry));
    expect(e.timeSensitive, isTrue);
  });
}
