import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_contact_repository.dart';
import 'package:hmm_console/core/data/local/local_tag_repository.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/contacts/domain/contact_duplicates.dart';
import 'package:hmm_console/features/contacts/domain/contact_merge.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact_field.dart';
import 'package:hmm_console/features/contacts/states/contact_merge_service.dart';

import '../../calendar/support/fake_calendar_repository.dart';
import '../data/contact_repository_fakes.dart';

/// Note tags by note id; only what the merge uses.
class _Tags implements ITagRepository {
  final Map<int, Set<int>> byNote = {};
  bool failOnRead = false;

  @override
  Future<List<Tag>> getTagsForNote(int noteId) async => [
    if (failOnRead) ...throw StateError('tags unavailable'),
    for (final id in byNote[noteId] ?? const <int>{})
      Tag(
        id: id,
        name: 't$id',
        isActivated: true,
        lastModified: DateTime(2026),
      ),
  ];

  @override
  Future<void> setNoteTags(int noteId, Set<int> tagIds) async =>
      byNote[noteId] = {...tagIds};

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Contact _c(String id, String first, {List<String> phones = const []}) =>
    Contact(
      id: id,
      contactType: ContactType.person,
      firstName: first,
      phones: [
        for (final p in phones) ContactPhone(label: 'mobile', number: p),
      ],
    );

void main() {
  late LocalContactRepository contacts;
  late _Tags tags;
  late FakeCalendarRepository calendar;

  setUp(() {
    contacts = LocalContactRepository(
      FakeNoteRepository(),
      FakeCatalogRepository(),
    );
    tags = _Tags();
    calendar = FakeCalendarRepository();
  });

  Future<(Contact, Contact)> seedPair() async {
    final a = await contacts.saveContact(
      _c('a', 'Amy', phones: ['4165550100']),
    );
    final b = await contacts.saveContact(
      _c('b', 'Amy', phones: ['+1 416 555 0100', '9055550199']),
    );
    tags.byNote[(await contacts.noteIdFor('a'))!] = {1};
    tags.byNote[(await contacts.noteIdFor('b'))!] = {1, 2};
    calendar.seed(
      CalendarEvent(
        id: 'ev1',
        title: 'Visit',
        start: FixedTime(DateTime.utc(2030), Duration.zero),
        updatedAt: DateTime.utc(2026),
        kind: EventKind.appointment,
        contact: const AppointmentContact(
          contactId: 'b',
          name: 'Amy (old)',
          phone: '905',
        ),
      ),
    );
    return (a, b);
  }

  Future<void> merge(Contact a, Contact b) => mergeContacts(
    contacts: contacts,
    tags: tags,
    calendar: calendar,
    merged: buildMerged(MergeDraft(kept: a, dropped: b)),
    dropped: b,
  );

  test('one contact remains, with links and tags moved over', () async {
    final (a, b) = await seedPair();
    await merge(a, b);

    final all = await contacts.getContacts();
    expect(all.map((c) => c.id), ['a']);
    expect(all.single.phones, hasLength(2));

    final dropped = await contacts.getContact('b');
    expect(dropped!.isActivated, isFalse);
    expect(dropped.mergedInto, 'a');

    final ev = calendar.events['ev1']!;
    expect(ev.contact!.contactId, 'a');
    expect(ev.contact!.name, 'Amy (old)');
    expect(ev.contact!.phone, '905');

    expect(tags.byNote[(await contacts.noteIdFor('a'))!], {1, 2});
  });

  test('running the same merge again changes nothing more', () async {
    final (a, b) = await seedPair();
    await merge(a, b);
    final kept = (await contacts.getContact('a'))!;
    await merge(kept, b);
    final again = (await contacts.getContact('a'))!;
    expect(again.phones, hasLength(2));
    expect(tags.byNote[(await contacts.noteIdFor('a'))!], {1, 2});
    expect((await contacts.getContacts()).map((c) => c.id), ['a']);
  });

  test('a dropped "me" does not take "me" away from the kept one', () async {
    final a = await contacts.saveContact(_c('a', 'Me'));
    final b = await contacts.saveContact(_c('b', 'Me').copyWith(isSelf: true));
    await mergeContacts(
      contacts: contacts,
      tags: tags,
      calendar: null,
      merged: buildMerged(MergeDraft(kept: a, dropped: b)),
      dropped: b,
    );
    expect((await contacts.getContact('a'))!.isSelf, isTrue);
    expect(
      (await contacts.getContactsRaw()).where((c) => c.isSelf),
      hasLength(1),
    );
  });

  test('not the same person: the pair stops showing', () async {
    final a = await contacts.saveContact(_c('a', 'Amy'));
    final b = await contacts.saveContact(_c('b', 'Amy'));
    expect(findDuplicatePairs(await contacts.getContactsRaw()), hasLength(1));
    await markNotDuplicates(contacts, a, b);
    expect(findDuplicatePairs(await contacts.getContactsRaw()), isEmpty);
  });

  test('a merge cut short still shows in Duplicates (I4)', () async {
    final a = await contacts.saveContact(_c('a', 'Ada'));
    final b = await contacts.saveContact(
      _c('b', 'Chaoyang').copyWith(isSelf: true),
    );
    final failing = _Tags()..failOnRead = true;
    await expectLater(
      mergeContacts(
        contacts: contacts,
        tags: failing,
        calendar: null,
        merged: buildMerged(MergeDraft(kept: a, dropped: b)),
        dropped: b,
      ),
      throwsA(isA<StateError>()),
    );
    final pairs = findDuplicatePairs(await contacts.getContactsRaw());
    expect(pairs.map((p) => {p.a.id, p.b.id}), [
      {'a', 'b'},
    ]);
    // Running it again finishes it.
    await mergeContacts(
      contacts: contacts,
      tags: tags,
      calendar: null,
      merged: buildMerged(MergeDraft(kept: a, dropped: b)),
      dropped: b,
    );
    expect(findDuplicatePairs(await contacts.getContactsRaw()), isEmpty);
    expect((await contacts.getContacts()).map((c) => c.id), ['a']);
  });
}
