import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/contact_duplicates.dart';
import '../../states/contact_duplicates_state.dart';

/// The route that merges contacts [a] and [b].
String contactMergeRoute(String a, String b) =>
    '/contacts/duplicates/merge?a=${Uri.encodeQueryComponent(a)}'
    '&b=${Uri.encodeQueryComponent(b)}';

String duplicateReasonsText(Set<DuplicateReason> r, AppLocalizations l) => [
  for (final x in DuplicateReason.values)
    if (r.contains(x))
      switch (x) {
        DuplicateReason.unfinished => l.contactDupReasonUnfinished,
        DuplicateReason.bothMe => l.contactDupReasonMe,
        DuplicateReason.phone => l.contactDupReasonPhone,
        DuplicateReason.email => l.contactDupReasonEmail,
        DuplicateReason.name => l.contactDupReasonName,
      },
].join(' · ');

/// Pairs of contacts that may be one person; a row opens Merge.
class ContactDuplicatesScreen extends ConsumerWidget {
  const ContactDuplicatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(duplicatePairsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.contactDupTitle),
        actions: const [HelpButton(helpId: HelpId.contactDuplicates)],
      ),
      body: async.when(
        loading: () =>
            const Center(child: CircularProgressIndicator.adaptive()),
        error: (_, _) => Center(child: Text(l.contactsLoadFailed)),
        data: (pairs) => pairs.isEmpty
            ? Center(
                child: Text(
                  l.contactDupEmpty,
                  key: const Key('contact-dup-empty'),
                ),
              )
            : ListView(
                children: [
                  for (final p in pairs)
                    ListTile(
                      key: Key('contact-dup-${p.a.id}-${p.b.id}'),
                      leading: const Icon(Icons.people_outline),
                      title: Text('${p.a.displayName}  ·  ${p.b.displayName}'),
                      subtitle: Text(duplicateReasonsText(p.reasons, l)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push(contactMergeRoute(p.a.id, p.b.id)),
                    ),
                ],
              ),
      ),
    );
  }
}
