import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/route_names.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../cheatsheet/data/cheatsheet_launcher.dart';
import '../../../cheatsheet/domain/entities/cheatsheet_source.dart';
import '../../../contacts/data/i_contact_repository.dart';
import '../../../contacts/domain/contact_groups.dart';
import '../../../contacts/domain/contact_hubs.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/presentation/contact_labels.dart';
import '../../../contacts/presentation/widgets/contact_photo.dart';
import '../../../contacts/states/contacts_state.dart';
import 'hub_contact_picker.dart';

const _allProviders = '/contacts?group=health';

/// Health roles first, in role order; everyone else after, by name.
int _hubOrder(Contact a, Contact b) {
  int rank(Contact c) {
    final i = healthRoles.indexOf(c.relationship.category);
    return i < 0 ? healthRoles.length : i;
  }

  final r = rank(a).compareTo(rank(b));
  return r != 0
      ? r
      : a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
}

/// The hub's Providers preview: current providers marked "Show on Health
/// hub", family doctor first, with Call and Directions. Tap opens the
/// contact; press and hold (or "All") opens Contacts filtered to Health.
class HealthProvidersSection extends ConsumerWidget {
  const HealthProvidersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(contactsStateProvider);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.healthProvidersTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (!(async.hasError && isContactsCloudApiUnavailable(async.error!)))
            TextButton(
              key: const Key('health-providers-add'),
              onPressed: () => showHubContactPicker(context),
              child: Text('+ ${l.healthProvidersAdd}'),
            ),
          TextButton(
            key: const Key('health-providers-all'),
            onPressed: () => context.push(_allProviders),
            child: Text(l.healthProvidersAll),
          ),
        ],
      ),
    );
    if (async.hasError && isContactsCloudApiUnavailable(async.error!)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          ListTile(
            key: const Key('health-providers-unavailable'),
            leading: const Icon(Icons.medical_services_outlined),
            title: Text(l.healthProvidersUnavailable),
          ),
        ],
      );
    }
    if (async.hasError && !async.hasValue) {
      // Type only: the error text can quote stored data.
      debugPrint(
        'Health providers failed to load (${async.error.runtimeType})',
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          ListTile(
            key: const Key('health-providers-failed'),
            leading: const Icon(Icons.error_outline),
            title: Text(l.healthProvidersLoadFailed),
            subtitle: Text(l.healthProvidersRetry),
            onTap: () => ref.invalidate(contactsStateProvider),
          ),
        ],
      );
    }
    final shown = [
      for (final c in async.value ?? const <Contact>[])
        if (isOnHub(c, 'health')) c,
    ]..sort(_hubOrder);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        if (async.hasValue && shown.isEmpty)
          ListTile(
            key: const Key('health-providers-empty'),
            leading: const Icon(Icons.person_add_alt),
            title: Text(l.healthProvidersEmpty),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showHubContactPicker(context),
          ),
        for (final c in shown) _ProviderRow(contact: c),
        if (shown.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
            child: Text(
              l.healthProvidersHoldHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _ProviderRow extends ConsumerWidget {
  const _ProviderRow({required this.contact});
  final Contact contact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final launch = ref.read(launchActionProvider);
    final phone = contact.phones.firstOrNull?.number;
    final address = contact.addresses.firstOrNull?.value;
    final id = contact.id;
    return ListTile(
      key: Key('health-provider-$id'),
      leading: ContactPhoto(contact: contact, size: 40),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            relationshipLabel(contact.relationship.category, l),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(contact.displayName),
        ],
      ),
      subtitle: phone == null ? null : Text(phone),
      onTap: () => context.pushNamed(
        RouterNames.contactDetail.name,
        pathParameters: {'id': id},
      ),
      onLongPress: () => context.push(_allProviders),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (phone != null)
            HmmIconButton(
              key: Key('health-provider-call-$id'),
              icon: Icons.call,
              tooltip: l.healthProvidersCall(contact.displayName),
              onPressed: () => launch(ValueAction.call, phone),
            ),
          if (address != null)
            HmmIconButton(
              key: Key('health-provider-directions-$id'),
              icon: Icons.directions,
              tooltip: l.healthProvidersDirections(contact.displayName),
              onPressed: () => launch(ValueAction.map, address),
            ),
        ],
      ),
    );
  }
}
