import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/data/contact_codec.dart';
import 'package:hmm_console/features/contacts/domain/contact_groups.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';

Map<String, dynamic> _base(Map<String, dynamic> rel) => {
  'id': 'c-1',
  'contactType': 'person',
  'firstName': 'Amy',
  'relationship': rel,
};

void main() {
  test('a contact saved before this build: current, on the hub, no keys', () {
    final c = ContactCodec.fromMap(_base({'category': 'doctor'}));
    expect(c.relationship.category, RelationshipCategory.doctor);
    expect(c.relationship.healthCurrent, isNull);
    expect(c.relationship.healthStatusSince, isNull);
    expect(c.relationship.showOnHealthHub, isNull);
    expect(showsOnHealthHub(c), isTrue);
    expect(ContactCodec.toMap(c)['relationship'], {'category': 'doctor'});
  });

  test('health keys round-trip', () {
    final c = ContactCodec.fromMap(
      _base({
        'category': 'doctor',
        'healthCurrent': false,
        'healthStatusSince': '2025-08-31',
        'showOnHealthHub': false,
      }),
    );
    expect(c.relationship.healthCurrent, isFalse);
    expect(c.relationship.healthStatusSince, DateTime(2025, 8, 31));
    expect(c.relationship.showOnHealthHub, isFalse);
    expect(ContactCodec.toMap(c)['relationship'], {
      'category': 'doctor',
      'healthCurrent': false,
      'healthStatusSince': '2025-08-31',
      'showOnHealthHub': false,
    });
  });

  test('new categories decode, and unknown relationship keys survive', () {
    final c = ContactCodec.fromMap(_base({'category': 'dentist', 'x': 1}));
    expect(c.relationship.category, RelationshipCategory.dentist);
    expect(ContactCodec.toMap(c)['relationship'], {
      'x': 1,
      'category': 'dentist',
    });
  });
}
