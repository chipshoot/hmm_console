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

bool isCurrentProvider(Contact c) =>
    isHealthRole(c.relationship.category) &&
    c.relationship.healthCurrent != false;

bool showsOnHealthHub(Contact c) =>
    isCurrentProvider(c) && c.relationship.showOnHealthHub != false;

/// [r] with category [next]; the health keys go when [next] isn't a health
/// role, so a contact that stops being a provider carries no stale status.
ContactRelationship withCategory(
  ContactRelationship r,
  RelationshipCategory next,
) => isHealthRole(next)
    ? r.copyWith(category: next)
    : r.copyWith(
        category: next,
        healthCurrent: null,
        healthStatusSince: null,
        showOnHealthHub: null,
      );
