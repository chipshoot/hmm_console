import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/database.dart';
import 'package:hmm_console/core/data/local/local_note_catalog_repository.dart';

void main() {
  test(
    'two first getOrCreateCatalog calls at once both get the one catalog',
    () async {
      final db = HmmDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = LocalNoteCatalogRepository(db);
      final results = await Future.wait([
        repo.getOrCreateCatalog('Hmm.HealthMan.Case', '{}'),
        repo.getOrCreateCatalog('Hmm.HealthMan.Case', '{}'),
        repo.getOrCreateCatalog('Hmm.HealthMan.Case', '{}'),
      ]);
      expect(results.map((c) => c.id).toSet(), hasLength(1));
      final all = await db.select(db.noteCatalogs).get();
      expect(all.where((c) => c.name == 'Hmm.HealthMan.Case'), hasLength(1));
    },
  );
}
