import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/presentation/appointment_sheet_scan.dart';
import 'package:hmm_console/features/calendar/presentation/widgets/appointment_editor.dart';
import 'package:hmm_console/features/calendar/states/event_edit_state.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/states/contacts_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _Contacts extends ContactsState {
  @override
  Future<List<Contact>> build() async => const [];
}

Widget _app(TargetPlatform platform, Widget child) => ProviderScope(
  overrides: [contactsStateProvider.overrideWith(_Contacts.new)],
  child: MaterialApp(
    theme: ThemeData(platform: platform),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  testWidgets('on iPhone the type picker is the iOS segmented control', (
    t,
  ) async {
    AppointmentMode? picked;
    final form = EventForm.newOn(
      DateTime(2030, 1, 20),
      DateTime(2026),
    ).copyWith(kind: EventKind.appointment);
    await t.pumpWidget(
      _app(
        TargetPlatform.iOS,
        AppointmentEditor(form: form, onChanged: (f) => picked = f.mode),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.byType(CupertinoSlidingSegmentedControl<AppointmentMode>),
      findsOneWidget,
    );
    expect(find.byType(SegmentedButton<AppointmentMode>), findsNothing);
    await t.tap(find.byKey(const Key('appointment-mode-video')));
    await t.pumpAndSettle();
    expect(picked, AppointmentMode.video);
  });

  testWidgets('a sheet can come from the scanner, the camera or the photo '
      'library', (t) async {
    SheetSource? chosen;
    await t.pumpWidget(
      _app(
        TargetPlatform.android,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                chosen = await chooseSheetSource(context, scanner: true),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet-source-scanner')), findsOneWidget);
    expect(find.byKey(const Key('sheet-source-camera')), findsOneWidget);
    await t.tap(find.byKey(const Key('sheet-source-library')));
    await t.pumpAndSettle();
    expect(chosen, SheetSource.library);
  });
}
