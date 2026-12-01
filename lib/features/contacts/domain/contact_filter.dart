import 'contact_groups.dart';
import 'entities/contact.dart';

/// What the Contacts list shows: everyone, one built-in group, one health
/// role, or one tag.
sealed class ContactFilter {
  const ContactFilter();
}

class AllContacts extends ContactFilter {
  const AllContacts();
  @override
  bool operator ==(Object other) => other is AllContacts;
  @override
  int get hashCode => 0;
}

class GroupFilter extends ContactFilter {
  const GroupFilter(this.group);
  final ContactGroup group;
  @override
  bool operator ==(Object other) =>
      other is GroupFilter && other.group == group;
  @override
  int get hashCode => group.hashCode;
}

class RoleFilter extends ContactFilter {
  const RoleFilter(this.role);
  final RelationshipCategory role;
  @override
  bool operator ==(Object other) => other is RoleFilter && other.role == role;
  @override
  int get hashCode => role.hashCode;
}

class TagFilter extends ContactFilter {
  const TagFilter(this.name);
  final String name;
  @override
  bool operator ==(Object other) => other is TagFilter && other.name == name;
  @override
  int get hashCode => name.hashCode;
}

/// The filter a `/contacts?group=|role=|tag=` link asks for. Anything this
/// build doesn't know (a typo, a newer build's group) opens everyone.
ContactFilter contactFilterFromQuery(Map<String, String> q) {
  final group = q['group'];
  if (group != null) {
    return switch (ContactGroup.values.where((g) => g.name == group)) {
      final m when m.isNotEmpty => GroupFilter(m.first),
      _ => const AllContacts(),
    };
  }
  final role = q['role'];
  if (role != null) {
    return switch (healthRoles.where((r) => r.name == role)) {
      final m when m.isNotEmpty => RoleFilter(m.first),
      _ => const AllContacts(),
    };
  }
  final tag = q['tag']?.trim();
  if (tag != null && tag.isNotEmpty) return TagFilter(tag);
  return const AllContacts();
}

/// Whether [c] shows under [f]. Former providers are left out of the Health
/// group and role filters unless [showFormer]; everyone and tags show them.
bool contactMatches(
  Contact c,
  ContactFilter f, {
  required bool showFormer,
  required List<String> tags,
}) {
  final cat = c.relationship.category;
  final hiddenFormer =
      !showFormer && isHealthRole(cat) && !isCurrentProvider(c);
  return switch (f) {
    AllContacts() => true,
    GroupFilter(:final group) =>
      groupOf(cat) == group && !(group == ContactGroup.health && hiddenFormer),
    RoleFilter(:final role) => cat == role && !hiddenFormer,
    TagFilter(:final name) => tags.contains(name),
  };
}
