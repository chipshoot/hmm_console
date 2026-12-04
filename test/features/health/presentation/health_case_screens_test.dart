import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/attachments/attachment_providers.dart';
import 'package:hmm_console/core/data/attachments/attachment_ref.dart';
import 'package:hmm_console/core/data/attachments/resolver/attachment_resolver.dart';
import 'package:hmm_console/core/data/attachments/widgets/attachment_image.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/settings/app_settings.dart';
import 'package:hmm_console/core/theme/app_colors.dart';
import 'package:hmm_console/features/notes/presentation/widgets/note_row.dart';
import 'package:hmm_console/features/notes/presentation/widgets/attached_notes_section.dart';
import 'package:hmm_console/core/help/help_registry.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/states/contact_duplicates_state.dart';
import 'package:hmm_console/features/contacts/states/contacts_state.dart';
import 'package:hmm_console/features/activity/domain/offset_date_time.dart';
import 'package:hmm_console/features/glucose/contract/glucose_errors.dart';
import 'package:hmm_console/features/glucose/domain/glucose_range.dart';
import 'package:hmm_console/features/glucose/domain/glucose_reading.dart';
import 'package:hmm_console/features/glucose/domain/glucose_report.dart';
import 'package:hmm_console/features/glucose/domain/glucose_units.dart';
import 'package:hmm_console/features/glucose/states/glucose_list_state.dart';
import 'package:hmm_console/features/glucose/states/glucose_providers.dart';
import 'package:hmm_console/features/glucose/states/glucose_report_state.dart';
import 'package:hmm_console/features/glucose/states/glucose_settings_providers.dart';
import 'package:hmm_console/features/health/data/i_health_case_repository.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/health/presentation/screens/health_case_form_screen.dart';
import 'package:hmm_console/features/health/presentation/screens/health_case_screen.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';
import 'package:hmm_console/features/notes/data/subsystem_anchor.dart';
import 'package:hmm_console/features/notes/states/attached_notes_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../../glucose/support/fake_glucose_repository.dart';

class _NullResolver implements IAttachmentResolver {
  @override
  Future<Uint8List?> resolve(AttachmentRef ref) async => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Range extends GlucoseRangeNotifier {
  @override
  GlucoseRange? build() =>
      const GlucoseRange(low: 4.0, high: 7.0, unit: GlucoseUnit.mmoll);
}

class _Unit extends GlucoseDisplayUnitNotifier {
  @override
  GlucoseUnit build() => GlucoseUnit.mmoll;
}

final _clock = DateTime(2026, 12, 3, 10);

GlucoseReading _g(String id, DateTime wall, num v) => GlucoseReading(
  id: id,
  takenAt: OffsetDateTime(wall, Duration.zero),
  glucose: GlucoseValue(v, GlucoseUnit.mmoll),
);

final _readings = [
  _g('a', DateTime.utc(2026, 11, 5, 8), 3.9),
  _g('b', DateTime.utc(2026, 11, 12, 8), 6.0),
  _g('c', DateTime.utc(2026, 11, 28, 8), 8.6),
  _g('d', DateTime.utc(2026, 12, 2, 8), 5.5),
];

class _Contacts extends ContactsState {
  _Contacts(this._list);
  final List<Contact> _list;
  @override
  Future<List<Contact>> build() async => _list;
}

Contact _person(String id, String name, {List<String>? hubs}) => Contact(
  id: id,
  contactType: ContactType.person,
  firstName: name,
  hubs: hubs,
);

final _drLi = _person('c-li', 'Dr Li', hubs: ['health']);
final _drWu = _person('c-wu', 'Dr Wu', hubs: ['health']);
final _friend = _person('c-friend', 'Sam', hubs: []);

class _Cases implements IHealthCaseRepository {
  _Cases([List<HealthCase>? seed]) : cases = [...?seed];
  final List<HealthCase> cases;
  final created = <(HealthCase, int)>[];
  final updated = <HealthCase>[];
  final deleted = <(int, int)>[];

  /// When true every write throws, like a full disk or a sync conflict.
  bool fail = false;

  @override
  Future<List<HealthCase>> listCases() async => cases;
  @override
  Future<HealthCase?> getCase(int id) async =>
      cases.where((c) => c.id == id).firstOrNull;
  @override
  Future<HealthCase> createCase(HealthCase c, {required int anchorId}) async {
    if (fail) throw StateError('write failed');
    created.add((c, anchorId));
    return c;
  }

  @override
  Future<HealthCase> updateCase(HealthCase c) async {
    if (fail) throw StateError('write failed');
    updated.add(c);
    return c;
  }

  @override
  Future<void> deleteCase(int id, {required int moveNotesTo}) async {
    if (fail) throw StateError('write failed');
    deleted.add((id, moveNotesTo));
    cases.removeWhere((c) => c.id == id);
  }
}

final _anchor = HmmNote(
  id: 50,
  uuid: 'hmm-subsystem-health',
  subject: 'Health',
  authorId: 1,
  catalogId: 9,
  createDate: DateTime(2026, 1, 1),
);

HmmNote _note(int id, String subject, int parent) => HmmNote(
  id: id,
  uuid: 'n$id',
  subject: subject,
  authorId: 1,
  catalogId: 1,
  parentNoteId: parent,
  createDate: DateTime(2026, 1, 1),
);

final _exam = HealthCase(
  id: 7,
  title: 'Annual exam 2026',
  date: DateTime(2026, 3, 14),
  extraFields: const {'doctor': 'Dr Li'},
);

Future<List<String>> _mount(
  WidgetTester t,
  _Cases repo,
  String start, {
  Map<int, List<HmmNote>> notesByParent = const {},
  List<Contact>? contacts,
  bool glucoseCloudApi = false,
  bool glucoseBroken = false,
  Map<String, String> mergeAliases = const {},
}) async {
  final visited = <String>[];
  final router = GoRouter(
    initialLocation: '/health',
    routes: [
      GoRoute(
        path: '/health',
        builder: (_, _) => const Scaffold(body: Text('hub')),
      ),
      GoRoute(
        path: '/health/cases/new',
        builder: (_, _) => const HealthCaseFormScreen(),
      ),
      GoRoute(
        path: '/health/cases/:id',
        builder: (_, s) =>
            HealthCaseScreen(caseId: int.parse(s.pathParameters['id']!)),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, s) => HealthCaseFormScreen(
              caseId: int.parse(s.pathParameters['id']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/notes/new',
        builder: (_, s) {
          visited.add(s.uri.toString());
          return const Scaffold(body: Text('editor'));
        },
      ),
      for (final p in ['/contacts/:id', '/glucose/report', '/notes/:id'])
        GoRoute(
          path: p,
          builder: (_, s) {
            visited.add(s.uri.toString());
            return const Scaffold(body: Text('elsewhere'));
          },
        ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        healthCaseRepositoryModeProvider.overrideWith((ref) => repo),
        healthAnchorProvider.overrideWith((ref) async => _anchor),
        attachedNotesProvider.overrideWith(
          (ref, id) async => notesByParent[id] ?? const [],
        ),
        contactsStateProvider.overrideWith(
          () => _Contacts(contacts ?? [_drLi, _drWu, _friend]),
        ),
        if (glucoseCloudApi)
          glucoseRepositoryProvider.overrideWith(
            (ref) => throw GlucoseCloudApiUnavailable(),
          )
        else if (glucoseBroken)
          glucoseRepositoryProvider.overrideWith(
            (ref) => throw StateError('database not ready'),
          )
        else
          glucoseRepositoryProvider.overrideWithValue(
            FakeGlucoseRepository(_readings),
          ),
        glucoseClockProvider.overrideWithValue(() => _clock),
        glucoseRangeProvider.overrideWith(_Range.new),
        glucoseDisplayUnitProvider.overrideWith(_Unit.new),
        selfContactProvider.overrideWithValue(null),
        contactMergeAliasesProvider.overrideWith((ref) async => mergeAliases),
        attachmentResolverProvider.overrideWith((ref) async => _NullResolver()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: ThemeData(extensions: const [AppColors.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  router.push(start);
  await t.pumpAndSettle();
  return visited;
}

void main() {
  testWidgets('form: an empty title is refused and nothing is saved', (
    t,
  ) async {
    final repo = _Cases();
    await _mount(t, repo, '/health/cases/new');
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    expect(find.text('Enter a title'), findsOneWidget);
    expect(repo.created, isEmpty);
  });

  testWidgets('form: a new case defaults to today, saves and goes back', (
    t,
  ) async {
    final repo = _Cases();
    await _mount(t, repo, '/health/cases/new');
    final today = DateUtils.dateOnly(DateTime.now());
    await t.enterText(
      find.byKey(const Key('health-case-form-title')),
      '  Annual exam 2026  ',
    );
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    expect(repo.created, hasLength(1));
    final (c, anchorId) = repo.created.single;
    expect(c.title, 'Annual exam 2026');
    expect(c.date, today);
    expect(anchorId, 50);
    expect(find.text('hub'), findsOneWidget);
  });

  testWidgets('form edit: prefilled, and saving keeps unknown fields', (
    t,
  ) async {
    final repo = _Cases([_exam]);
    await _mount(t, repo, '/health/cases/7/edit');
    expect(find.text('Annual exam 2026'), findsOneWidget);
    await t.enterText(
      find.byKey(const Key('health-case-form-title')),
      'Annual exam',
    );
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    final saved = repo.updated.single;
    expect(saved.id, 7);
    expect(saved.title, 'Annual exam');
    expect(saved.date, DateTime(2026, 3, 14));
    expect(saved.extraFields, {'doctor': 'Dr Li'});
  });

  testWidgets('case screen shows the case and its notes; New note attaches', (
    t,
  ) async {
    final visited = await _mount(
      t,
      _Cases([_exam]),
      '/health/cases/7',
      notesByParent: {
        7: [_note(10, 'Blood test form', 7)],
      },
    );
    expect(find.byKey(const Key('health-case-title')), findsOneWidget);
    expect(find.text('Annual exam 2026'), findsWidgets);
    expect(find.byKey(const Key('health-case-date')), findsOneWidget);
    expect(find.text('Blood test form'), findsOneWidget);
    await t.tap(find.byKey(const Key('health-case-new-note')));
    await t.pumpAndSettle();
    expect(visited, ['/notes/new?parent=7']);
  });

  testWidgets('delete: cancel keeps the case', (t) async {
    final repo = _Cases([_exam]);
    await _mount(t, repo, '/health/cases/7');
    await t.tap(find.byKey(const Key('health-case-delete')));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(repo.deleted, isEmpty);
    expect(find.byKey(const Key('health-case-title')), findsOneWidget);
  });

  testWidgets('delete: says the notes stay, moves them to Health, goes back', (
    t,
  ) async {
    final repo = _Cases([_exam]);
    await _mount(
      t,
      repo,
      '/health/cases/7',
      notesByParent: {
        7: [_note(10, 'a', 7), _note(11, 'b', 7)],
      },
    );
    await t.tap(find.byKey(const Key('health-case-delete')));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Its 2 notes stay, under Health.'),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('health-case-delete-confirm')));
    await t.pumpAndSettle();
    expect(repo.deleted, [(7, 50)]);
    expect(find.text('hub'), findsOneWidget);
  });

  testWidgets('a failed save says so and stays on the form', (t) async {
    final repo = _Cases()..fail = true;
    await _mount(t, repo, '/health/cases/new');
    await t.enterText(
      find.byKey(const Key('health-case-form-title')),
      'Annual exam 2026',
    );
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't save the case"), findsOneWidget);
    expect(find.byKey(const Key('health-case-form-title')), findsOneWidget);
    // Still editable: the Save button is not stuck in its busy state.
    repo.fail = false;
    await t.tap(find.byKey(const Key('health-case-form-save')));
    await t.pumpAndSettle();
    expect(repo.created, hasLength(1));
  });

  testWidgets('a failed delete says so and stays on the case', (t) async {
    final repo = _Cases([_exam])..fail = true;
    await _mount(t, repo, '/health/cases/7');
    await t.tap(find.byKey(const Key('health-case-delete')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-case-delete-confirm')));
    await t.pumpAndSettle();
    expect(find.text("Couldn't delete the case"), findsOneWidget);
    expect(find.byKey(const Key('health-case-title')), findsOneWidget);
  });

  testWidgets('a missing case says it no longer exists', (t) async {
    await _mount(t, _Cases(), '/health/cases/99');
    expect(find.text('This case no longer exists'), findsOneWidget);
    expect(find.byKey(const Key('health-case-delete')), findsNothing);
  });

  group('case details on the form', () {
    Future<void> save(WidgetTester t) async {
      await t.ensureVisible(find.byKey(const Key('health-case-form-save')));
      await t.tap(find.byKey(const Key('health-case-form-save')));
      await t.pumpAndSettle();
    }

    testWidgets('summary and doctor save', (t) async {
      final repo = _Cases();
      await _mount(t, repo, '/health/cases/new');
      await t.enterText(
        find.byKey(const Key('health-case-form-title')),
        'Knee',
      );
      await t.enterText(
        find.byKey(const Key('health-case-form-summary')),
        'Left knee pain',
      );
      await t.tap(find.byKey(const Key('health-case-form-doctor')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('health-doctor-c-li')));
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('health-case-form-doctor')),
          matching: find.text('Dr Li'),
        ),
        findsOneWidget,
      );
      await save(t);
      final c = repo.created.single.$1;
      expect(c.summary, 'Left knee pain');
      expect(c.doctorContactId, 'c-li');
      expect(c.closed, isFalse);
    });

    testWidgets('the doctor picker lists only Health hub contacts', (t) async {
      await _mount(t, _Cases(), '/health/cases/new');
      await t.tap(find.byKey(const Key('health-case-form-doctor')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('health-doctor-c-li')), findsOneWidget);
      expect(find.byKey(const Key('health-doctor-c-wu')), findsOneWidget);
      expect(find.byKey(const Key('health-doctor-c-friend')), findsNothing);
      expect(find.byKey(const Key('health-doctor-none')), findsOneWidget);
    });

    testWidgets('choosing None clears the doctor', (t) async {
      final repo = _Cases([_exam.copyWith(doctorContactId: 'c-li')]);
      await _mount(t, repo, '/health/cases/7/edit');
      await t.tap(find.byKey(const Key('health-case-form-doctor')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('health-doctor-none')));
      await t.pumpAndSettle();
      await save(t);
      expect(repo.updated.single.doctorContactId, isNull);
    });

    testWidgets('edit shows the stored period; clearing it saves none', (
      t,
    ) async {
      final repo = _Cases([
        _exam.copyWith(
          readingsFrom: DateTime(2026, 11, 1),
          readingsTo: DateTime(2026, 11, 30),
        ),
      ]);
      await _mount(t, repo, '/health/cases/7/edit');
      expect(
        find.descendant(
          of: find.byKey(const Key('health-case-form-period')),
          matching: find.textContaining('Nov 1'),
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('health-case-form-period-clear')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('health-case-form-period-clear')),
        findsNothing,
      );
      await save(t);
      expect(repo.updated.single.readingsFrom, isNull);
      expect(repo.updated.single.readingsTo, isNull);
    });

    for (final (label, from, to) in [
      (
        'older than the picker allows',
        DateTime(2001, 1, 1),
        DateTime(2001, 2, 1),
      ),
      ('ending after today', DateTime(2026, 11, 1), DateTime(2099, 1, 1)),
    ]) {
      testWidgets('a stored period $label still opens the picker', (t) async {
        await _mount(
          t,
          _Cases([_exam.copyWith(readingsFrom: from, readingsTo: to)]),
          '/health/cases/7/edit',
        );
        await t.tap(find.byKey(const Key('health-case-form-period')));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.byType(DateRangePickerDialog), findsOneWidget);
      });
    }

    testWidgets('editing keeps the period and doctor when untouched', (
      t,
    ) async {
      final repo = _Cases([
        _exam.copyWith(
          doctorContactId: 'c-wu',
          readingsFrom: DateTime(2026, 11, 1),
          readingsTo: DateTime(2026, 11, 30),
        ),
      ]);
      await _mount(t, repo, '/health/cases/7/edit');
      await save(t);
      final saved = repo.updated.single;
      expect(saved.doctorContactId, 'c-wu');
      expect(saved.readingsFrom, DateTime(2026, 11, 1));
      expect(saved.readingsTo, DateTime(2026, 11, 30));
      expect(saved.extraFields, {'doctor': 'Dr Li'});
    });

    testWidgets('Closed switch closes with today', (t) async {
      final repo = _Cases([_exam]);
      await _mount(t, repo, '/health/cases/7/edit');
      await t.ensureVisible(find.byKey(const Key('health-case-form-closed')));
      await t.tap(find.byKey(const Key('health-case-form-closed')));
      await t.pumpAndSettle();
      await save(t);
      final closed = repo.updated.single;
      expect(closed.closed, isTrue);
      expect(closed.closedOn, DateUtils.dateOnly(DateTime.now()));
    });

    testWidgets('turning Closed off reopens and clears closedOn', (t) async {
      final repo = _Cases([
        _exam.copyWith(closed: true, closedOn: DateTime(2026, 4, 1)),
      ]);
      await _mount(t, repo, '/health/cases/7/edit');
      await t.ensureVisible(find.byKey(const Key('health-case-form-closed')));
      await t.tap(find.byKey(const Key('health-case-form-closed')));
      await t.pumpAndSettle();
      await save(t);
      expect(repo.updated.single.closed, isFalse);
      expect(repo.updated.single.closedOn, isNull);
    });

    testWidgets('iOS: the doctor picker is an action sheet', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final repo = _Cases();
      await _mount(t, repo, '/health/cases/new');
      await t.enterText(
        find.byKey(const Key('health-case-form-title')),
        'Knee',
      );
      await t.tap(find.byKey(const Key('health-case-form-doctor')));
      await t.pumpAndSettle();
      expect(find.byType(CupertinoActionSheet), findsOneWidget);
      await t.tap(find.byKey(const Key('health-doctor-c-wu')));
      await t.pumpAndSettle();
      await save(t);
      expect(repo.created.single.$1.doctorContactId, 'c-wu');
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('editing a closed case keeps closedOn', (t) async {
      final repo = _Cases([
        _exam.copyWith(closed: true, closedOn: DateTime(2026, 4, 1)),
      ]);
      await _mount(t, repo, '/health/cases/7/edit');
      await t.enterText(
        find.byKey(const Key('health-case-form-title')),
        'Annual exam',
      );
      await save(t);
      expect(repo.updated.single.closed, isTrue);
      expect(repo.updated.single.closedOn, DateTime(2026, 4, 1));
    });

    testWidgets('form help lists summary, doctor, period and closed', (
      t,
    ) async {
      await _mount(t, _Cases(), '/health/cases/new');
      final l = AppLocalizations.of(
        t.element(find.byType(HealthCaseFormScreen)),
      );
      expect(helpFor(HelpId.healthCaseEdit, l).entries.map((e) => e.icon), [
        Icons.calendar_today_outlined,
        Icons.notes,
        Icons.medical_services_outlined,
        Icons.date_range,
        Icons.check_circle_outline,
      ]);
    });
  });

  group('case screen details', () {
    final detailed = _exam.copyWith(
      summary: 'Yearly check-up and bloods',
      doctorContactId: 'c-li',
      closed: true,
      closedOn: DateTime(2026, 4, 1),
    );

    testWidgets('shows Closed, summary and doctor; doctor opens the contact', (
      t,
    ) async {
      final visited = await _mount(t, _Cases([detailed]), '/health/cases/7');
      expect(find.byKey(const Key('health-case-closed')), findsOneWidget);
      expect(find.text('Yearly check-up and bloods'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('health-case-doctor')),
          matching: find.text('Dr Li'),
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('health-case-doctor')));
      await t.pumpAndSettle();
      expect(visited.last, '/contacts/c-li');
    });

    testWidgets('an open case has no Closed label', (t) async {
      await _mount(t, _Cases([_exam]), '/health/cases/7');
      expect(find.byKey(const Key('health-case-closed')), findsNothing);
      expect(find.byKey(const Key('health-case-summary')), findsNothing);
    });

    testWidgets('a merged-away doctor follows the merge', (t) async {
      final visited = await _mount(
        t,
        _Cases([detailed.copyWith(doctorContactId: 'c-old')]),
        '/health/cases/7',
        mergeAliases: {'c-old': 'c-li'},
      );
      final row = find.byKey(const Key('health-case-doctor'));
      expect(
        find.descendant(of: row, matching: find.text('Dr Li')),
        findsOneWidget,
      );
      await t.tap(row);
      await t.pumpAndSettle();
      expect(visited.last, '/contacts/c-li');
    });

    testWidgets('the form shows and keeps the merged doctor', (t) async {
      final repo = _Cases([_exam.copyWith(doctorContactId: 'c-old')]);
      await _mount(
        t,
        repo,
        '/health/cases/7/edit',
        mergeAliases: {'c-old': 'c-li'},
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('health-case-form-doctor')),
          matching: find.text('Dr Li'),
        ),
        findsOneWidget,
      );
      await t.ensureVisible(find.byKey(const Key('health-case-form-save')));
      await t.tap(find.byKey(const Key('health-case-form-save')));
      await t.pumpAndSettle();
      expect(repo.updated.single.doctorContactId, 'c-li');
    });

    testWidgets('a missing doctor contact hides the row', (t) async {
      await _mount(t, _Cases([detailed]), '/health/cases/7', contacts: [_drWu]);
      expect(find.byKey(const Key('health-case-doctor')), findsNothing);
      expect(find.text('Yearly check-up and bloods'), findsOneWidget);
    });
  });

  group('case readings card', () {
    final withPeriod = _exam.copyWith(
      readingsFrom: DateTime(2026, 11, 1),
      readingsTo: DateTime(2026, 11, 30),
    );

    testWidgets('matches the report for the same window; opens the report', (
      t,
    ) async {
      final visited = await _mount(t, _Cases([withPeriod]), '/health/cases/7');
      final card = find.byKey(const Key('health-case-readings'));
      expect(card, findsOneWidget);
      final window = caseReadingsWindow(
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
        _clock,
      )!;
      final container = ProviderScope.containerOf(
        t.element(find.byKey(const Key('health-case-readings'))),
      );
      final data = await container.read(glucoseReportProvider(window).future);
      expect(data.report.stats.count, 3);
      String within(String text) => text;
      expect(
        find.descendant(of: card, matching: find.textContaining('(30 days)')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining(
            within('${data.report.stats.inRangePct}%'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining(
            data.report.stats.average!.toStringAsFixed(1),
          ),
        ),
        findsOneWidget,
      );
      await t.ensureVisible(
        find.byKey(const Key('health-case-readings-report')),
      );
      await t.tap(find.byKey(const Key('health-case-readings-report')));
      await t.pumpAndSettle();
      expect(visited.last, '/glucose/report?from=2026-11-01&to=2026-11-30');
    });

    testWidgets('a period older than a year shows the clamped window', (
      t,
    ) async {
      final visited = await _mount(
        t,
        _Cases([
          _exam.copyWith(
            readingsFrom: DateTime(2024, 1, 1),
            readingsTo: DateTime(2027, 2, 1),
          ),
        ]),
        '/health/cases/7',
      );
      final card = find.byKey(const Key('health-case-readings'));
      expect(
        find.descendant(of: card, matching: find.textContaining('(365 days)')),
        findsOneWidget,
      );
      await t.ensureVisible(
        find.byKey(const Key('health-case-readings-report')),
      );
      await t.tap(find.byKey(const Key('health-case-readings-report')));
      await t.pumpAndSettle();
      expect(visited.last, '/glucose/report?from=2025-12-04&to=2026-12-03');
    });

    testWidgets('no period: Set readings period opens the form', (t) async {
      await _mount(t, _Cases([_exam]), '/health/cases/7');
      expect(find.byKey(const Key('health-case-readings')), findsNothing);
      await t.ensureVisible(find.byKey(const Key('health-case-readings-set')));
      await t.tap(find.byKey(const Key('health-case-readings-set')));
      await t.pumpAndSettle();
      expect(find.byType(HealthCaseFormScreen), findsOneWidget);
    });

    testWidgets('Cloud API glucose mode hides the card', (t) async {
      await _mount(
        t,
        _Cases([withPeriod]),
        '/health/cases/7',
        glucoseCloudApi: true,
      );
      expect(find.byKey(const Key('health-case-readings')), findsNothing);
      expect(find.byKey(const Key('health-case-readings-set')), findsNothing);
      expect(find.text('Annual exam 2026'), findsWidgets);
    });

    testWidgets('a broken glucose store hides the card, not the case', (
      t,
    ) async {
      await _mount(t, _Cases([_exam]), '/health/cases/7', glucoseBroken: true);
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('health-case-title')), findsOneWidget);
      expect(find.byKey(const Key('health-case-readings-set')), findsNothing);
      expect(find.byType(AttachedNotesSection), findsOneWidget);
    });

    testWidgets('case help lists readings, and no Documents section', (
      t,
    ) async {
      await _mount(t, _Cases([_exam]), '/health/cases/7');
      final l = AppLocalizations.of(t.element(find.byType(HealthCaseScreen)));
      final icons = helpFor(HelpId.healthCase, l).entries.map((e) => e.icon);
      expect(icons, contains(Icons.show_chart));
      expect(icons, isNot(contains(Icons.folder_outlined)));
    });

    testWidgets('case notes are rich rows: one row per note with its photo', (
      t,
    ) async {
      VaultRef img(String p) => VaultRef(
        path: p,
        originalName: 'image_picker_$p.jpg',
        contentType: 'image/jpeg',
        byteSize: 10,
      );
      final note = HmmNote(
        id: 275,
        uuid: 'n275',
        subject: '早上查体',
        authorId: 1,
        catalogId: 1,
        parentNoteId: 7,
        createDate: DateTime(2026, 11, 28),
        attachments: NoteAttachments(images: [img('v/a'), img('v/b')]),
      );
      final visited = await _mount(
        t,
        _Cases([_exam]),
        '/health/cases/7',
        notesByParent: {
          7: [note],
        },
      );
      expect(find.byKey(const Key('health-case-documents')), findsNothing);
      await t.ensureVisible(find.byType(NoteRow));
      expect(find.byType(NoteRow), findsOneWidget);
      expect(
        t.widget<NoteRow>(find.byType(NoteRow)).density,
        NoteRowDensity.rich,
      );
      // One thumbnail for the note, not one row per photo.
      expect(find.byType(AttachmentImage), findsOneWidget);
      expect(find.textContaining('image_picker'), findsNothing);
      // Detach stays beside the row.
      final l = AppLocalizations.of(t.element(find.byType(HealthCaseScreen)));
      expect(find.byTooltip(l.notesDetachTooltip), findsOneWidget);
      await t.tap(find.byType(NoteRow));
      await t.pumpAndSettle();
      expect(visited, contains('/notes/275'));
    });
  });
}
