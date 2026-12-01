import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/local_contact_repository.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';

import 'contact_repository_fakes.dart';

void main() {
  test('noteIdsByContactId maps each active contact to its note', () async {
    final repo = LocalContactRepository(
      FakeNoteRepository(),
      FakeCatalogRepository(),
    );
    final a = await repo.saveContact(
      const Contact(id: '', contactType: ContactType.person, firstName: 'A'),
    );
    final b = await repo.saveContact(
      const Contact(id: '', contactType: ContactType.person, firstName: 'B'),
    );
    final ids = await repo.noteIdsByContactId();
    expect(ids[a.id], await repo.noteIdFor(a.id));
    expect(ids[b.id], await repo.noteIdFor(b.id));
    expect(ids[a.id], isNot(ids[b.id]));

    await repo.deactivateContact(b.id);
    expect((await repo.noteIdsByContactId()).containsKey(b.id), isFalse);
  });
}
