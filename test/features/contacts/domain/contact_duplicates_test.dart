import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/data/contact_codec.dart';
import 'package:hmm_console/features/contacts/domain/contact_duplicates.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact_field.dart';

Contact _c(
  String id, {
  String? first,
  String? last,
  List<String> phones = const [],
  List<String> emails = const [],
  bool self = false,
  bool active = true,
  List<String> notDup = const [],
}) {
  final c = Contact(
    id: id,
    contactType: ContactType.person,
    firstName: first,
    lastName: last,
    phones: [for (final p in phones) ContactPhone(label: 'mobile', number: p)],
    emails: [for (final e in emails) ContactEmail(label: 'home', address: e)],
    isSelf: self,
    isActivated: active,
  );
  return notDup.isEmpty ? c : c.withNotDuplicateOf(notDup);
}

void main() {
  group('normalise', () {
    test('phones compare on the last 10 digits', () {
      expect(
        normalizePhone('+1 (416) 555-0100'),
        normalizePhone('416-555-0100'),
      );
      expect(normalizePhone('555-0100'), '5550100');
    });
    test('emails trim and lower-case', () {
      expect(normalizeEmail(' Amy@X.com'), 'amy@x.com');
    });
    test('names collapse spaces and case', () {
      expect(normalizeName(' amy  li '), normalizeName('Amy Li'));
    });
  });

  group('stored markers', () {
    test('notDuplicateOf and mergedInto round-trip, absent when unset', () {
      final c = _c(
        'a',
        first: 'Amy',
      ).withNotDuplicateOf(['b']).withMergedInto('k');
      final map = ContactCodec.toMap(c);
      expect(map['notDuplicateOf'], ['b']);
      expect(map['mergedInto'], 'k');
      final back = ContactCodec.fromMap(map);
      expect(back.notDuplicateOf, ['b']);
      expect(back.mergedInto, 'k');
      final plain = ContactCodec.toMap(_c('a', first: 'Amy'));
      expect(plain.containsKey('notDuplicateOf'), isFalse);
      expect(plain.containsKey('mergedInto'), isFalse);
    });
  });

  group('findDuplicatePairs', () {
    test('same phone in different forms', () {
      final p = findDuplicatePairs([
        _c('a', first: 'Amy', phones: ['+1 (416) 555-0100']),
        _c('b', first: 'Bob', phones: ['416-555-0100']),
      ]);
      expect(p, hasLength(1));
      expect(p.single.reasons, {DuplicateReason.phone});
    });

    test('same email', () {
      final p = findDuplicatePairs([
        _c('a', first: 'Amy', emails: [' Amy@X.com']),
        _c('b', first: 'Bob', emails: ['amy@x.com']),
      ]);
      expect(p.single.reasons, {DuplicateReason.email});
    });

    test('same name', () {
      final p = findDuplicatePairs([
        _c('a', first: 'amy ', last: 'li'),
        _c('b', first: 'Amy', last: 'Li'),
      ]);
      expect(p.single.reasons, {DuplicateReason.name});
    });

    test('two "me" contacts always match, and come first', () {
      final p = findDuplicatePairs([
        _c('x', first: 'Zed', phones: ['1112223333']),
        _c('y', first: 'Yan', phones: ['1112223333']),
        _c('a', first: 'Me One', self: true),
        _c('b', first: 'Me Two', self: true),
      ]);
      expect(p, hasLength(2));
      expect(p.first.reasons, contains(DuplicateReason.bothMe));
    });

    test('phone and name together give one pair with both reasons', () {
      final p = findDuplicatePairs([
        _c('a', first: 'Amy', last: 'Li', phones: ['4165550100']),
        _c('b', first: 'Amy', last: 'Li', phones: ['416 555 0100']),
      ]);
      expect(p, hasLength(1));
      expect(p.single.reasons, {DuplicateReason.phone, DuplicateReason.name});
    });

    test('a dismissed pair is skipped, either side', () {
      expect(
        findDuplicatePairs([
          _c('a', first: 'Amy', notDup: ['b']),
          _c('b', first: 'Amy'),
        ]),
        isEmpty,
      );
      expect(
        findDuplicatePairs([
          _c('a', first: 'Amy'),
          _c('b', first: 'Amy', notDup: ['a']),
        ]),
        isEmpty,
      );
    });

    test('deactivated contacts and empty names are not compared', () {
      expect(
        findDuplicatePairs([
          _c('a', first: 'Amy'),
          _c('b', first: 'Amy', active: false),
        ]),
        isEmpty,
      );
      expect(findDuplicatePairs([_c('a'), _c('b')]), isEmpty);
    });

    test('three copies of one person give three pairs', () {
      final p = findDuplicatePairs([
        _c('a', first: 'Amy'),
        _c('b', first: 'Amy'),
        _c('c', first: 'Amy'),
      ]);
      expect(p, hasLength(3));
      final keys = {for (final x in p) '${x.a.id}${x.b.id}'};
      expect(keys, {'ab', 'ac', 'bc'});
    });
  });

  group('review fixes', () {
    test('an unfinished merge stays offered, even if dismissed (I4)', () {
      final p = findDuplicatePairs([
        _c('k', first: 'Ada'),
        _c('d', first: 'Chaoyang', notDup: ['k']).withMergedInto('k'),
      ]);
      expect(p, hasLength(1));
      expect(p.single.reasons, {DuplicateReason.unfinished});
    });

    test('merge aliases follow merged ids, with a hop cap (I5)', () {
      final all = [
        _c('a', first: 'A', active: false).withMergedInto('b'),
        _c('b', first: 'B', active: false).withMergedInto('c'),
        _c('c', first: 'C'),
        _c('x', first: 'X', active: false).withMergedInto('y'),
        _c('y', first: 'Y', active: false).withMergedInto('x'),
      ];
      final aliases = mergeAliases(all);
      expect(followMerges('a', aliases), 'c');
      expect(followMerges('c', aliases), 'c');
      expect(followMerges('zzz', aliases), 'zzz');
      // A cycle ends instead of looping.
      expect(['x', 'y'], contains(followMerges('x', aliases)));
    });
  });
}
