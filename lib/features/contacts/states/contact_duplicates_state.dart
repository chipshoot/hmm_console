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
