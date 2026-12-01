import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/domain/contact_groups.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';

Contact _c(RelationshipCategory cat, {bool? current, bool? onHub}) => Contact(
  id: 'x',
  contactType: ContactType.person,
  relationship: ContactRelationship(
    category: cat,
    healthCurrent: current,
    showOnHealthHub: onHub,
  ),
);

void main() {
  test('every category maps to its group', () {
    const expected = {
      RelationshipCategory.self: ContactGroup.family,
      RelationshipCategory.spouse: ContactGroup.family,
      RelationshipCategory.parent: ContactGroup.family,
      RelationshipCategory.child: ContactGroup.family,
      RelationshipCategory.family: ContactGroup.family,
      RelationshipCategory.doctor: ContactGroup.health,
      RelationshipCategory.dentist: ContactGroup.health,
      RelationshipCategory.specialist: ContactGroup.health,
      RelationshipCategory.hospital: ContactGroup.health,
      RelationshipCategory.pharmacy: ContactGroup.health,
      RelationshipCategory.physio: ContactGroup.health,
      RelationshipCategory.insurer: ContactGroup.insurance,
      RelationshipCategory.friend: ContactGroup.friends,
      RelationshipCategory.other: ContactGroup.other,
    };
    for (final c in RelationshipCategory.values) {
      expect(groupOf(c), expected[c], reason: c.name);
    }
  });

  test('health roles, in role order; only doctor and dentist are single', () {
    expect(healthRoles, [
      RelationshipCategory.doctor,
      RelationshipCategory.dentist,
      RelationshipCategory.specialist,
      RelationshipCategory.hospital,
      RelationshipCategory.pharmacy,
      RelationshipCategory.physio,
    ]);
    expect(RelationshipCategory.values.where(isSingleHolderRole).toSet(), {
      RelationshipCategory.doctor,
      RelationshipCategory.dentist,
    });
    expect(isHealthRole(RelationshipCategory.insurer), isFalse);
  });

  test('showsOnHealthHub: missing keys mean current and shown', () {
    expect(showsOnHealthHub(_c(RelationshipCategory.doctor)), isTrue);
    expect(isCurrentProvider(_c(RelationshipCategory.doctor)), isTrue);
    expect(
      showsOnHealthHub(_c(RelationshipCategory.doctor, onHub: false)),
      isFalse,
    );
    expect(
      showsOnHealthHub(_c(RelationshipCategory.doctor, current: false)),
      isFalse,
    );
    expect(
      isCurrentProvider(_c(RelationshipCategory.doctor, current: false)),
      isFalse,
    );
    expect(showsOnHealthHub(_c(RelationshipCategory.friend)), isFalse);
    expect(isCurrentProvider(_c(RelationshipCategory.friend)), isFalse);
  });

  test('withCategory clears health keys only when leaving health roles', () {
    final r = ContactRelationship(
      category: RelationshipCategory.doctor,
      healthCurrent: false,
      healthStatusSince: DateTime(2025, 8, 31),
      showOnHealthHub: false,
    );
    final friend = withCategory(r, RelationshipCategory.friend);
    expect(friend.category, RelationshipCategory.friend);
    expect(friend.healthCurrent, isNull);
    expect(friend.healthStatusSince, isNull);
    expect(friend.showOnHealthHub, isNull);
    final dentist = withCategory(r, RelationshipCategory.dentist);
    expect(dentist.category, RelationshipCategory.dentist);
    expect(dentist.healthCurrent, isFalse);
    expect(dentist.healthStatusSince, DateTime(2025, 8, 31));
    expect(dentist.showOnHealthHub, isFalse);
  });
}
