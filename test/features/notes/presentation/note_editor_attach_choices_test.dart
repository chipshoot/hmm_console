import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/note_location.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/theme/app_colors.dart';
import 'package:hmm_console/features/health/data/i_health_case_repository.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/data/subsystem_anchor.dart';
import 'package:hmm_console/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:hmm_console/features/notes/states/mutate_note_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _FakeMutate implements MutateNote {
  int? createdParent;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
  @override
  Future<HmmNote> createGeneral({
    required String subject,
    String? markdownBody,
    int? parentNoteId,
    DateTime? noteDate,
    NoteLocation? location,
  }) async {
    createdParent = parentNoteId;
    return HmmNote(
      id: 1,
      uuid: 'u',
      subject: subject,
      authorId: 1,
      createDate: DateTime(2026, 1, 1),
      parentNoteId: parentNoteId,
    );
  }
}

class _Cases implements IHealthCaseRepository {
  @override
  Future<List<HealthCase>> listCases() async => [
    HealthCase(id: 5, title: 'Annual exam 2026', date: DateTime(2026, 3, 14)),
    HealthCase(id: 4, title: 'Knee physio', date: DateTime(2025, 11, 2)),
  ];
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

HmmNote _anchor(int id, String key, String subject) => HmmNote(
  id: id,
  uuid: 'hmm-subsystem-$key',
  subject: subject,
  authorId: 1,
  catalogId: 9,
  createDate: DateTime(2026, 1, 1),
);

Future<_FakeMutate> _mount(
  WidgetTester t, {
  int? presetParentId,
  Locale locale = const Locale('en'),
  bool casesFail = false,
}) async {
  final fake = _FakeMutate();
  final router = GoRouter(
    initialLocation: '/editor',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('Home')),
        routes: [
          GoRoute(
            path: 'editor',
            builder: (_, _) => NoteEditorScreen(presetParentId: presetParentId),
          ),
        ],
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        mutateNoteProvider.overrideWithValue(fake),
        subsystemAnchorsProvider.overrideWith(
          (ref) async => [
            _anchor(40, 'automobile', 'Automobile'),
            _anchor(50, 'health', 'Health'),
          ],
        ),
        healthCaseRepositoryModeProvider.overrideWith(
          (ref) => casesFail
              ? throw const HealthCasesCloudApiUnavailable()
              : _Cases(),
        ),
      ],
      child: MaterialApp.router(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        theme: ThemeData(extensions: const [AppColors.light]),
      ),
    ),
  );
  await t.pumpAndSettle();
  return fake;
}

void main() {
  testWidgets('the strip offers None, the anchors, then each case', (t) async {
    await _mount(t);
    await t.tap(find.byType(DropdownButton<int?>));
    await t.pumpAndSettle();
    for (final label in [
      'None',
      'Automobile',
      'Health',
      'Health › Annual exam 2026',
      'Health › Knee physio',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    final exam = t.getTopLeft(find.text('Health › Annual exam 2026').last).dy;
    final knee = t.getTopLeft(find.text('Health › Knee physio').last).dy;
    expect(exam, lessThan(knee));
  });

  testWidgets('a note attached to a case shows that case, and keeps it', (
    t,
  ) async {
    final fake = await _mount(t, presetParentId: 5);
    expect(find.text('Health › Annual exam 2026'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Title'), 'Blood test');
    await t.tap(find.text('Save'));
    await t.pump();
    expect(fake.createdParent, 5);
  });

  testWidgets('choosing Health attaches the note to the Health anchor', (
    t,
  ) async {
    final fake = await _mount(t, presetParentId: 5);
    await t.tap(find.byType(DropdownButton<int?>));
    await t.pumpAndSettle();
    await t.tap(find.text('Health').last);
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Title'), 'Doctor');
    await t.tap(find.text('Save'));
    await t.pump();
    expect(fake.createdParent, 50);
  });

  testWidgets('cases unavailable: the anchors are still offered', (t) async {
    await _mount(t, casesFail: true);
    await t.tap(find.byType(DropdownButton<int?>));
    await t.pumpAndSettle();
    expect(find.text('Health'), findsWidgets);
    expect(find.textContaining('›'), findsNothing);
  });

  testWidgets('the strip label and anchor names are localized', (t) async {
    await _mount(t, locale: const Locale('zh'), presetParentId: 40);
    expect(find.text('关联到子系统'), findsOneWidget);
    expect(find.text('车辆'), findsOneWidget);
  });
}
