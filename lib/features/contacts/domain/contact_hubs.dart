import 'contact_groups.dart';
import 'entities/contact.dart';

/// The hubs a contact can be shown on. Health exists today; a Family or
/// Work hub adds its id here and needs nothing else from Contacts.
const contactHubIds = <String>['health'];

/// The hubs [c] shows on. A contact that never had its hubs set reads as on
/// the Health hub when it has a health role, unless an earlier build marked
/// it former or hidden from the hub (those keys are kept as unknown
/// relationship keys).
List<String> effectiveHubs(Contact c) {
  final explicit = c.hubs;
  if (explicit != null) return explicit;
  final rel = c.relationship;
  final legacyOff =
      rel.extraFields['healthCurrent'] == false ||
      rel.extraFields['showOnHealthHub'] == false;
  return isHealthRole(rel.category) && !legacyOff ? const ['health'] : const [];
}

bool isOnHub(Contact c, String hub) => effectiveHubs(c).contains(hub);

/// [c] with [hub] switched [on], written as an explicit list so the choice
/// sticks (and syncs).
Contact withHub(Contact c, String hub, bool on) {
  final now = effectiveHubs(c);
  final next = on
      ? [...now, if (!now.contains(hub)) hub]
      : [
          for (final h in now)
            if (h != hub) h,
        ];
  return c.copyWith(hubs: next);
}
