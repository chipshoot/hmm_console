import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/data/contact_codec.dart';
import 'package:hmm_console/features/contacts/domain/contact_hubs.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';

Contact _c(
  RelationshipCategory cat, {
  List<String>? hubs,
  Map<String, dynamic> relExtras = const {},
}) => Contact(
  id: 'x',
  contactType: ContactType.person,
  hubs: hubs,
  relationship: ContactRelationship(category: cat, extraFields: relExtras),
);

Map<String, dynamic> _json(Map<String, dynamic> rel, {List<String>? hubs}) => {
  'id': 'c-1',
  'contactType': 'person',
  'firstName': 'Amy',
  'relationship': rel,
  'hubs': ?hubs,
};

void main() {
  test('missing hubs: a health role is on the Health hub, others are not', () {
    expect(contactHubIds, ['health']);
    expect(effectiveHubs(_c(RelationshipCategory.doctor)), ['health']);
    expect(effectiveHubs(_c(RelationshipCategory.pharmacy)), ['health']);
    expect(effectiveHubs(_c(RelationshipCategory.friend)), isEmpty);
  });

  test('a contact the previous build marked former or hidden stays off', () {
    expect(
      effectiveHubs(
        _c(RelationshipCategory.doctor, relExtras: {'healthCurrent': false}),
      ),
      isEmpty,
    );
    expect(
      effectiveHubs(
        _c(RelationshipCategory.doctor, relExtras: {'showOnHealthHub': false}),
      ),
      isEmpty,
    );
  });

  test('an explicit list wins', () {
    expect(effectiveHubs(_c(RelationshipCategory.doctor, hubs: [])), isEmpty);
    expect(effectiveHubs(_c(RelationshipCategory.friend, hubs: ['health'])), [
      'health',
    ]);
    expect(
      isOnHub(_c(RelationshipCategory.friend, hubs: ['health']), 'health'),
      isTrue,
    );
  });

  test('withHub writes an explicit list from what the contact has now', () {
    expect(withHub(_c(RelationshipCategory.friend), 'health', true).hubs, [
      'health',
    ]);
    expect(
      withHub(_c(RelationshipCategory.doctor), 'health', false).hubs,
      isEmpty,
    );
    // A second hub keeps the default one.
    expect(withHub(_c(RelationshipCategory.doctor), 'work', true).hubs, [
      'health',
      'work',
    ]);
    // Switching on twice doesn't duplicate.
    expect(
      withHub(
        _c(RelationshipCategory.friend, hubs: ['health']),
        'health',
        true,
      ).hubs,
      ['health'],
    );
  });

  test('codec: hubs round-trips, and is not written when never set', () {
    final c = ContactCodec.fromMap(
      _json({'category': 'friend'}, hubs: ['health']),
    );
    expect(c.hubs, ['health']);
    expect(ContactCodec.toMap(c)['hubs'], ['health']);
    final none = ContactCodec.fromMap(_json({'category': 'friend'}));
    expect(none.hubs, isNull);
    expect(ContactCodec.toMap(none).containsKey('hubs'), isFalse);
  });

  test('codec: the previous build\'s health keys survive untouched', () {
    final rel = {
      'category': 'doctor',
      'healthCurrent': false,
      'healthStatusSince': '2025-08-31',
      'showOnHealthHub': false,
    };
    final c = ContactCodec.fromMap(_json(rel));
    expect(ContactCodec.toMap(c)['relationship'], rel);
    expect(effectiveHubs(c), isEmpty);
  });
}
