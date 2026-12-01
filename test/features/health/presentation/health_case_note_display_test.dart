import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/navigation/route_names.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/rendering/note_display.dart';
import 'package:hmm_console/l10n/gen/app_localizations_en.dart';

void main() {
  final l = AppLocalizationsEn();
  final caseNote = HmmNote(
    id: 7,
    uuid: 'c7',
    subject: 'Annual exam 2026',
    content: '{"note":{"content":{"HealthCase":{"date":"2026-03-14"}}}}',
    authorId: 1,
    catalogId: 20,
    createDate: DateTime.utc(2026),
  );

  test('a case note in Notes opens its case screen, titled by the case', () {
    final registry = ProviderContainer().read(noteDisplayRegistryProvider);
    final t = registry.targetFor(caseNote, 'Hmm.HealthMan.Case');
    expect(t?.route, RouterNames.healthCase);
    expect(t?.params, {'id': '7'});
    expect(
      registry.title(caseNote, 'Hmm.HealthMan.Case', l),
      'Annual exam 2026',
    );
  });

  test('its row never shows the JSON body', () {
    final registry = ProviderContainer().read(noteDisplayRegistryProvider);
    final d = registry.noteDisplay(caseNote, 'Hmm.HealthMan.Case', l);
    expect(d.title, 'Annual exam 2026');
    expect(d.preview, isNot(contains('{')));
  });
}
