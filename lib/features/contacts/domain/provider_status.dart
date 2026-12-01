import 'contact_groups.dart';
import 'entities/contact.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Makes [target] the current provider for its role, shown on the Health hub.
/// For a one-at-a-time role (family doctor, dentist), every other current
/// provider of that role becomes former. Returns the changed contacts,
/// [target] included; nobody is deleted.
List<Contact> makeCurrent(Contact target, List<Contact> all, DateTime today) {
  final day = _day(today);
  final role = target.relationship.category;
  final retired = <Contact>[
    if (isSingleHolderRole(role))
      for (final c in all)
        if (c.id != target.id &&
            c.relationship.category == role &&
            isCurrentProvider(c))
          markFormer(c, day),
  ];
  return [
    ...retired,
    target.copyWith(
      relationship: target.relationship.copyWith(
        healthCurrent: true,
        showOnHealthHub: true,
        healthStatusSince: day,
      ),
    ),
  ];
}

/// A former provider: off the hub, dated [today]. The contact stays.
Contact markFormer(Contact c, DateTime today) => c.copyWith(
  relationship: c.relationship.copyWith(
    healthCurrent: false,
    showOnHealthHub: false,
    healthStatusSince: _day(today),
  ),
);

Contact setShowOnHub(Contact c, bool on) =>
    c.copyWith(relationship: c.relationship.copyWith(showOnHealthHub: on));
