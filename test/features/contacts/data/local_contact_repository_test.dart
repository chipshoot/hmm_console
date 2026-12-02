import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/hmm_note_input.dart';
import 'package:hmm_console/core/data/local/local_contact_repository.dart';
import 'package:hmm_console/features/contacts/data/i_contact_repository.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';

import 'package:hmm_console/features/notes/data/models/hmm_note.dart';

import 'contact_repository_fakes.dart';

HmmNote _rawNote(int id, String subject, String content) => HmmNote(
  id: id,
  uuid: 'raw$id',
  subject: subject,
  authorId: 1,
  createDate: DateTime(2026),
  catalogId: 7,
  content: content,
);

void main() {
  late LocalContactRepository repo;
  late FakeNoteRepository notes;

  setUp(() {
    notes = FakeNoteRepository();
    repo = LocalContactRepository(notes, FakeCatalogRepository());
  });

  Contact person(String name, {bool isSelf = false}) => Contact(
    id: '',
    contactType: ContactType.person,
    firstName: name,
    isSelf: isSelf,
  );

  test('saving mints an id when the caller supplies none', () async {
    final saved = await repo.saveContact(person('Ada'));
    expect(saved.id, isNotEmpty);
  });

  test('saving stores under the subject identity, not the name', () async {
    final saved = await repo.saveContact(person('Ada'));
    expect(notes.stored.single.subject, contactSubjectFor(saved.id));
  });

  test(
    'renaming updates in place rather than creating a second note',
    () async {
      final saved = await repo.saveContact(person('Ada'));
      await repo.saveContact(saved.copyWith(firstName: 'Grace'));

      expect(notes.stored, hasLength(1));
      expect((await repo.getContact(saved.id))!.firstName, 'Grace');
    },
  );

  test('getContacts hides deactivated contacts by default', () async {
    final saved = await repo.saveContact(person('Ada'));
    await repo.deactivateContact(saved.id);

    expect(await repo.getContacts(), isEmpty);
    expect(await repo.getContacts(includeDeactivated: true), hasLength(1));
  });

  test(
    'a deactivated contact still resolves by id, so references degrade',
    () async {
      final saved = await repo.saveContact(person('Ada'));
      await repo.deactivateContact(saved.id);

      final found = await repo.getContact(saved.id);
      expect(found, isNotNull);
      expect(found!.isActivated, isFalse);
    },
  );

  group('two "me" contacts arriving by sync', () {
    HmmNote selfNote(int id, String contactId, String name, DateTime? mod) =>
        HmmNote(
          id: id,
          uuid: 'raw$id',
          subject: contactSubjectFor(contactId),
          authorId: 1,
          createDate: DateTime(2026),
          lastModifiedDate: mod,
          catalogId: 7,
          content: jsonEncode({
            'note': {
              'content': {
                'Contact': {
                  'id': contactId,
                  'contactType': 'person',
                  'firstName': name,
                  'isSelf': true,
                },
              },
            },
          }),
        );

    test('only the most recently changed one is me', () async {
      // The phone's own "me", then a newer one made on another device.
      notes.stored
        ..add(selfNote(1, 'iphone-me', 'Ada', DateTime(2026, 11, 1)))
        ..add(selfNote(2, 'android-me', 'Ada', DateTime(2026, 12, 1)));

      final all = await repo.getContacts();
      expect(all.where((c) => c.isSelf).map((c) => c.id), ['android-me']);
      expect((await repo.getContact('android-me'))!.isSelf, isTrue);
      expect((await repo.getContact('iphone-me'))!.isSelf, isFalse);
    });

    test('getContactsRaw still shows both stored "me" flags', () async {
      notes.stored
        ..add(selfNote(1, 'iphone-me', 'Ada', DateTime(2026, 11, 1)))
        ..add(selfNote(2, 'android-me', 'Ada', DateTime(2026, 12, 1)));
      final raw = await repo.getContactsRaw();
      expect(raw.where((c) => c.isSelf), hasLength(2));
      expect((await repo.getContacts()).where((c) => c.isSelf), hasLength(1));
    });

    test('the same answer on every device, even with equal times', () async {
      final t = DateTime(2026, 12, 1);
      notes.stored
        ..add(selfNote(1, 'b-me', 'Ada', t))
        ..add(selfNote(2, 'a-me', 'Ada', t));
      expect(
        (await repo.getContacts()).where((c) => c.isSelf).map((c) => c.id),
        ['b-me'],
      );
    });

    test('saving the winner clears the stale flag in storage', () async {
      notes.stored
        ..add(selfNote(1, 'iphone-me', 'Ada', DateTime(2026, 11, 1)))
        ..add(selfNote(2, 'android-me', 'Ada', DateTime(2026, 12, 1)));
      final me = (await repo.getContact('android-me'))!;
      await repo.saveContact(me.copyWith(firstName: 'Ada L'));
      // Un-marking it later must not bring the old one back as me.
      await repo.saveContact(
        (await repo.getContact('android-me'))!.copyWith(isSelf: false),
      );
      expect((await repo.getContacts()).where((c) => c.isSelf), isEmpty);
    });

    test('marking one as me later clears the stale flag for good', () async {
      notes.stored
        ..add(selfNote(1, 'iphone-me', 'Ada', DateTime(2026, 11, 1)))
        ..add(selfNote(2, 'android-me', 'Ada', DateTime(2026, 12, 1)));
      final old = (await repo.getContact('iphone-me'))!;
      await repo.saveContact(old.copyWith(isSelf: true));
      final all = await repo.getContacts();
      expect(all.where((c) => c.isSelf).map((c) => c.id), ['iphone-me']);
    });
  });

  test('setting isSelf clears it from every other contact', () async {
    final ada = await repo.saveContact(person('Ada', isSelf: true));
    final grace = await repo.saveContact(person('Grace', isSelf: true));

    expect((await repo.getContact(grace.id))!.isSelf, isTrue);
    expect((await repo.getContact(ada.id))!.isSelf, isFalse);
  });

  test('saving a non-self contact leaves the existing self alone', () async {
    final ada = await repo.saveContact(person('Ada', isSelf: true));
    await repo.saveContact(person('Grace'));

    expect((await repo.getContact(ada.id))!.isSelf, isTrue);
  });

  test('an unreadable note is omitted from the list, not fatal', () async {
    await repo.saveContact(person('Ada'));
    notes.stored.add(_rawNote(99, 'Contact:broken', 'not json'));

    expect(await repo.getContacts(), hasLength(1));
  });

  test(
    'a decoded contact with a blank id is skipped, never an identity',
    () async {
      notes.stored.add(
        _rawNote(
          50,
          'Contact:',
          jsonEncode({
            'note': {
              'content': {
                'Contact': {
                  'id': '',
                  'contactType': 'person',
                  'firstName': 'X',
                },
              },
            },
          }),
        ),
      );

      expect(await repo.getContacts(includeDeactivated: true), isEmpty);
      expect(await repo.getContact(''), isNull);
      // Blank id is never an identity: deactivating it is "not found", and it
      // writes nothing.
      await expectLater(
        repo.deactivateContact(''),
        throwsA(isA<ContactNotFound>()),
      );
      expect(notes.stored, hasLength(1));
      expect(notes.stored.single.content, contains('"firstName":"X"'));
    },
  );

  test('saving over an unreadable note updates it, not a duplicate', () async {
    notes.stored.add(_rawNote(60, contactSubjectFor('abc'), 'not json'));
    await repo.saveContact(
      Contact(id: 'abc', contactType: ContactType.person, firstName: 'Ada'),
    );

    expect(notes.stored, hasLength(1));
    expect((await repo.getContact('abc'))!.firstName, 'Ada');
  });

  test('lists beyond one page', () async {
    for (var i = 0; i < 105; i++) {
      await repo.saveContact(person('P$i'));
    }
    expect(await repo.getContacts(), hasLength(105));
  });

  test(
    'a malformed "isActivated": "false" stays hidden from getContacts',
    () async {
      notes.stored.add(
        _rawNote(
          70,
          contactSubjectFor('m1'),
          jsonEncode({
            'note': {
              'content': {
                'Contact': {
                  'id': 'm1',
                  'contactType': 'person',
                  'firstName': 'Gone',
                  'isActivated': 'false',
                },
              },
            },
          }),
        ),
      );

      expect(await repo.getContacts(), isEmpty);
      expect(await repo.getContacts(includeDeactivated: true), hasLength(1));
    },
  );

  test('an update keeps every other key in the note envelope', () async {
    notes.stored.add(
      _rawNote(
        80,
        contactSubjectFor('e1'),
        jsonEncode({
          'note': {
            'content': {
              'Contact': {
                'id': 'e1',
                'contactType': 'person',
                'firstName': 'A',
              },
              'ContactPhoto': {'x': 1},
            },
            'schemaVersion': 2,
          },
          'top': true,
        }),
      ),
    );

    final existing = (await repo.getContact('e1'))!;
    await repo.saveContact(existing.copyWith(firstName: 'B'));

    final json = jsonDecode(notes.stored.single.content!) as Map;
    expect(json['top'], true);
    expect(json['note']['schemaVersion'], 2);
    expect(json['note']['content']['ContactPhoto'], {'x': 1});
    expect(json['note']['content']['Contact']['firstName'], 'B');
  });

  test('an update over unparsable content writes a fresh envelope', () async {
    notes.stored.add(_rawNote(81, contactSubjectFor('e2'), '{broken'));
    await repo.saveContact(
      const Contact(id: 'e2', contactType: ContactType.person, firstName: 'C'),
    );
    final json = jsonDecode(notes.stored.single.content!) as Map;
    expect(json['note']['content']['Contact']['firstName'], 'C');
  });

  group('not found and unreadable are reported, never silent', () {
    test('deactivating an unknown id throws ContactNotFound', () async {
      await expectLater(
        repo.deactivateContact('nope'),
        throwsA(isA<ContactNotFound>().having((e) => e.id, 'id', 'nope')),
      );
      expect(notes.stored, isEmpty);
    });

    test('getContact on an unreadable note throws ContactUnreadable', () async {
      notes.stored.add(_rawNote(90, contactSubjectFor('u1'), 'not json'));
      await expectLater(
        repo.getContact('u1'),
        throwsA(isA<ContactUnreadable>().having((e) => e.id, 'id', 'u1')),
      );
    });

    test(
      'getContact on a note with no Contact payload throws unreadable',
      () async {
        notes.stored.add(
          _rawNote(
            91,
            contactSubjectFor('u2'),
            jsonEncode({
              'note': {'content': {}},
            }),
          ),
        );
        await expectLater(
          repo.getContact('u2'),
          throwsA(isA<ContactUnreadable>()),
        );
      },
    );

    test('getContact on an absent id still returns null', () async {
      expect(await repo.getContact('absent'), isNull);
    });

    test(
      'deactivating an unreadable contact throws and writes nothing',
      () async {
        notes.stored.add(_rawNote(92, contactSubjectFor('u3'), 'not json'));
        await expectLater(
          repo.deactivateContact('u3'),
          throwsA(isA<ContactUnreadable>()),
        );
        expect(notes.stored.single.content, 'not json');
      },
    );
  });

  test('an unreadable note is logged by id, never by its JSON', () async {
    final logs = <String>[];
    final saved = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) => logs.add(m ?? '');
    addTearDown(() => debugPrint = saved);

    notes.stored.add(
      _rawNote(95, contactSubjectFor('p1'), '{"phone":"555-SECRET"'),
    );
    await repo.getContacts();

    expect(logs.join('\n'), contains('95'));
    expect(logs.join('\n'), isNot(contains('555-SECRET')));
  });

  test('a routine update logs nothing', () async {
    final saved = await repo.saveContact(person('Ada'));
    final logs = await _captureLogs(
      () => repo.saveContact(saved.copyWith(firstName: 'Grace')),
    );
    expect(logs, isEmpty);
  });

  test('getContacts orders by family name, part-wise', () async {
    await repo.saveContact(
      const Contact(
        id: 'lin',
        contactType: ContactType.person,
        firstName: 'Amy',
        lastName: 'Lin',
      ),
    );
    await repo.saveContact(
      const Contact(
        id: 'li',
        contactType: ContactType.person,
        firstName: 'Zoe',
        lastName: 'Li',
      ),
    );
    await repo.saveContact(
      const Contact(
        id: 'adams',
        contactType: ContactType.person,
        firstName: 'Zed',
        lastName: 'Adams',
      ),
    );
    expect(
      [for (final c in await repo.getContacts()) c.id],
      ['adams', 'li', 'lin'],
    );
  });
  group('photo', () {
    const ref = VaultRef(
      path: 'n/1/a.jpg',
      contentType: 'image/jpeg',
      byteSize: 10,
    );

    test('save with a photo, read it back', () async {
      final saved = await repo.saveContact(person('Jane').copyWith(photo: ref));
      expect((await repo.getContact(saved.id))!.photo, ref);
    });

    test('saving without photo change keeps the photo', () async {
      final saved = await repo.saveContact(person('Jane').copyWith(photo: ref));
      final read = (await repo.getContact(saved.id))!;
      await repo.saveContact(read.copyWith(firstName: 'Janet'));
      final again = (await repo.getContact(saved.id))!;
      expect(again.firstName, 'Janet');
      expect(again.photo, ref);
    });

    test('photo: null removes it and keeps other attachment keys', () async {
      final saved = await repo.saveContact(person('Jane'));
      final noteId = notes.stored.single.id;
      await notes.updateNote(
        noteId,
        HmmNoteUpdate(
          attachments: NoteAttachments(
            primaryImage: ref,
            extra: const {'future': 1},
          ),
        ),
      );
      final read = (await repo.getContact(saved.id))!;
      expect(read.photo, ref);

      await repo.saveContact(read.copyWith(photo: null));
      final att = notes.stored.single.effectiveAttachments;
      expect(att.primaryImage, isNull);
      expect(att.extra['future'], 1);
      expect((await repo.getContact(saved.id))!.photo, isNull);
    });

    test("another contact taking isSelf keeps the first one's photo", () async {
      final ada = await repo.saveContact(
        person('Ada', isSelf: true).copyWith(photo: ref),
      );
      await repo.saveContact(person('Grace', isSelf: true));
      final read = (await repo.getContact(ada.id))!;
      expect(read.isSelf, isFalse);
      expect(read.photo, ref);
    });

    test('noteIdFor returns the note id, null for unknown', () async {
      final saved = await repo.saveContact(person('Jane'));
      expect(await repo.noteIdFor(saved.id), notes.stored.single.id);
      expect(await repo.noteIdFor('nope'), isNull);
    });
  });
}

/// Captures debugPrint output for [body], restoring it before returning (the
/// widget binding checks debugPrint is unchanged before tear-downs run).
Future<List<String>> _captureLogs(Future<void> Function() body) async {
  final logs = <String>[];
  final saved = debugPrint;
  debugPrint = (String? m, {int? wrapWidth}) => logs.add(m ?? '');
  try {
    await body();
  } finally {
    debugPrint = saved;
  }
  return logs;
}
