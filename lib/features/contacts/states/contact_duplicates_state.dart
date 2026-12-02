import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repository_providers.dart';
import '../domain/contact_duplicates.dart';
import 'contacts_state.dart';

/// Possible duplicate contacts, from the stored contacts (both "me" flags
/// visible). Re-reads whenever the address book changes.
final duplicatePairsProvider = FutureProvider<List<DuplicatePair>>((ref) async {
  await ref.watch(contactsStateProvider.future);
  final raw = await ref.watch(contactRepositoryModeProvider).getContactsRaw();
  return findDuplicatePairs(raw);
});

/// Merged-away contact id -> kept id, so links made before a merge reached
/// this device still find the person. Empty when contacts can't be read.
final contactMergeAliasesProvider = FutureProvider<Map<String, String>>((
  ref,
) async {
  try {
    await ref.watch(contactsStateProvider.future);
    final all = await ref
        .watch(contactRepositoryModeProvider)
        .getContacts(includeDeactivated: true);
    return mergeAliases(all);
  } catch (_) {
    return const {};
  }
});
