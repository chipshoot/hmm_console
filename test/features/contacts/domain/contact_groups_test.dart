import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/domain/contact_groups.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';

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

  test('withCategory changes only the category', () {
    const r = ContactRelationship(category: RelationshipCategory.doctor);
    expect(
      withCategory(r, RelationshipCategory.dentist).category,
      RelationshipCategory.dentist,
    );
  });
}
