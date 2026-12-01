import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/domain/contact_filter.dart';
import 'package:hmm_console/features/contacts/domain/contact_groups.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';

Contact _c(RelationshipCategory cat) => Contact(
  id: 'x',
  contactType: ContactType.person,
  relationship: ContactRelationship(category: cat),
);

void main() {
  test('query parameters pick a filter; anything unknown is All', () {
    expect(
      contactFilterFromQuery({'group': 'health'}),
      const GroupFilter(ContactGroup.health),
    );
    expect(
      contactFilterFromQuery({'role': 'dentist'}),
      const RoleFilter(RelationshipCategory.dentist),
    );
    expect(
      contactFilterFromQuery({'tag': 'Co-worker'}),
      const TagFilter('Co-worker'),
    );
    expect(contactFilterFromQuery({'group': 'bogus'}), const AllContacts());
    expect(contactFilterFromQuery({'role': 'nurse'}), const AllContacts());
    expect(contactFilterFromQuery({'role': 'friend'}), const AllContacts());
    expect(contactFilterFromQuery({'tag': '  '}), const AllContacts());
    expect(contactFilterFromQuery(const {}), const AllContacts());
  });

  test('tags match by name', () {
    final doc = _c(RelationshipCategory.doctor);
    expect(
      contactMatches(doc, const TagFilter('Kids'), tags: const ['Kids']),
      isTrue,
    );
    expect(
      contactMatches(doc, const TagFilter('Co-worker'), tags: const ['Kids']),
      isFalse,
    );
    expect(contactMatches(doc, const AllContacts(), tags: const []), isTrue);
  });

  test('groups and roles match by category', () {
    final dentist = _c(RelationshipCategory.dentist);
    bool m(ContactFilter f) => contactMatches(dentist, f, tags: const []);
    expect(m(const GroupFilter(ContactGroup.health)), isTrue);
    expect(m(const GroupFilter(ContactGroup.family)), isFalse);
    expect(m(const RoleFilter(RelationshipCategory.dentist)), isTrue);
    expect(m(const RoleFilter(RelationshipCategory.doctor)), isFalse);
  });
}
