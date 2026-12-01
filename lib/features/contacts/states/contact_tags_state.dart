import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/local/local_tag_repository.dart';
import '../../../core/data/repository_providers.dart';
import '../data/i_contact_repository.dart';
import 'contacts_state.dart';

/// Thrown when a contact's tags can't be saved because its note isn't found.
class ContactNoteMissing implements Exception {
  const ContactNoteMissing(this.contactId);
  final String contactId;
  @override
  String toString() => 'ContactNoteMissing($contactId)';
}

/// Contact id -> its tags. Tags are note tags on the contact's note, so this
/// joins the live note tags to the contacts' note ids; it re-reads when the
/// address book changes.
final contactTagsProvider = StreamProvider<Map<String, List<NoteTagLabel>>>((
  ref,
) async* {
  await ref.watch(contactsStateProvider.future);
  final ids = await ref
      .watch(contactRepositoryModeProvider)
      .noteIdsByContactId();
  await for (final byNote in ref.watch(tagRepositoryProvider).watchNoteTags()) {
    yield {for (final e in ids.entries) e.key: byNote[e.value] ?? const []};
  }
});

/// Sets contact [contactId]'s tags to exactly [names], creating new ones.
/// Goes through `setNoteTags`, which bumps the note so the change syncs.
Future<void> saveContactTags({
  required IContactRepository contacts,
  required ITagRepository tags,
  required String contactId,
  required List<String> names,
}) async {
  final noteId = await contacts.noteIdFor(contactId);
  if (noteId == null) throw ContactNoteMissing(contactId);
  final ids = <int>{};
  for (final n in names) {
    ids.add((await tags.ensureTag(n)).id);
  }
  await tags.setNoteTags(noteId, ids);
}
