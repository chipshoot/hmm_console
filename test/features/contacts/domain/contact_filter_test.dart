import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/domain/contact_filter.dart';
import 'package:hmm_console/features/contacts/domain/contact_groups.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';

Contact _c(RelationshipCategory cat, {bool? current}) => Contact(
  id: 'x',
  contactType: ContactType.person,
  relationship: ContactRelationship(category: cat, healthCurrent: current),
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

  test('a former doctor shows under Health only with Show former', () {
    final former = _c(RelationshipCategory.doctor, current: false);
    bool m(ContactFilter f, {bool showFormer = false}) =>
        contactMatches(former, f, showFormer: showFormer, tags: const ['Kids']);
    expect(m(const GroupFilter(ContactGroup.health)), isFalse);
    expect(m(const GroupFilter(ContactGroup.health), showFormer: true), isTrue);
    expect(m(const RoleFilter(RelationshipCategory.doctor)), isFalse);
    expect(m(const AllContacts()), isTrue);
    expect(m(const TagFilter('Kids')), isTrue);
    expect(m(const TagFilter('Co-worker')), isFalse);
  });

  test('groups and roles match by category', () {
    final dentist = _c(RelationshipCategory.dentist);
    bool m(ContactFilter f) =>
        contactMatches(dentist, f, showFormer: false, tags: const []);
    expect(m(const GroupFilter(ContactGroup.health)), isTrue);
    expect(m(const GroupFilter(ContactGroup.family)), isFalse);
    expect(m(const RoleFilter(RelationshipCategory.dentist)), isTrue);
    expect(m(const RoleFilter(RelationshipCategory.doctor)), isFalse);
  });
}
