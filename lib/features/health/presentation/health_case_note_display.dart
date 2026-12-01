import 'package:intl/intl.dart';

import '../../../core/data/local/local_health_case_repository.dart'
    show healthCaseCatalogName;
import '../../../core/navigation/route_names.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../notes/data/models/hmm_note.dart';
import '../../notes/rendering/note_display.dart';
import '../data/health_case_codec.dart';

/// How a health case's note reads in the Notes UI: its title, its date as
/// the preview (never the JSON body), and a tap opens the case screen.
class HealthCaseNoteDisplay implements NoteDisplayEntry {
  const HealthCaseNoteDisplay();

  static const catalogName = healthCaseCatalogName;

  @override
  String title(HmmNote note, AppLocalizations l) => note.subject;

  @override
  NoteDisplay display(HmmNote note, AppLocalizations l) {
    final c = HealthCaseCodec.fromNote(
      id: note.id,
      subject: note.subject,
      content: note.content,
    );
    return (
      title: note.subject,
      preview: c.date == null ? '' : DateFormat.yMMMd().format(c.date!),
    );
  }

  @override
  NoteTarget? target(HmmNote note) =>
      (route: RouterNames.healthCase, params: {'id': '${note.id}'});
}
