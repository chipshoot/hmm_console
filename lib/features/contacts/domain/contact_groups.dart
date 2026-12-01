import 'entities/contact.dart';

/// The built-in groups of the address book, from the relationship field.
/// Users make their own groups with tags.
enum ContactGroup { family, health, insurance, friends, other }

/// Health roles, in the order they are listed everywhere (family doctor
/// first).
const healthRoles = <RelationshipCategory>[
  RelationshipCategory.doctor,
  RelationshipCategory.dentist,
  RelationshipCategory.specialist,
  RelationshipCategory.hospital,
  RelationshipCategory.pharmacy,
  RelationshipCategory.physio,
];

ContactGroup groupOf(RelationshipCategory c) => switch (c) {
  RelationshipCategory.self ||
  RelationshipCategory.spouse ||
  RelationshipCategory.parent ||
  RelationshipCategory.child ||
  RelationshipCategory.family => ContactGroup.family,
  RelationshipCategory.doctor ||
  RelationshipCategory.dentist ||
  RelationshipCategory.specialist ||
  RelationshipCategory.hospital ||
  RelationshipCategory.pharmacy ||
  RelationshipCategory.physio => ContactGroup.health,
  RelationshipCategory.insurer => ContactGroup.insurance,
  RelationshipCategory.friend => ContactGroup.friends,
  RelationshipCategory.other => ContactGroup.other,
};

bool isHealthRole(RelationshipCategory c) => healthRoles.contains(c);

/// Roles with one current provider at a time: "Make current" swaps them.
bool isSingleHolderRole(RelationshipCategory c) =>
    c == RelationshipCategory.doctor || c == RelationshipCategory.dentist;

/// [r] with category [next]. (Roles carry no extra state of their own.)
ContactRelationship withCategory(
  ContactRelationship r,
  RelationshipCategory next,
) => r.copyWith(category: next);
