import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/data_mode.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/automobile_records/data/repositories/insurance_repository.dart';
import 'package:hmm_console/features/automobile_records/domain/entities/auto_insurance_policy.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/insurance_policies_screen.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/insurance_policy_form_screen.dart';
import 'package:hmm_console/features/automobile_records/states/insurance_policies_state.dart';
import 'package:hmm_console/features/automobile_records/states/insurance_renewal_service.dart';
import 'package:hmm_console/features/calendar/contract/i_calendar_repository.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/gas_log/data/repositories/automobile_repository.dart';
import 'package:hmm_console/features/gas_log/domain/entities/automobile.dart';
import 'package:hmm_console/features/gas_log/states/automobiles_state.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

final _now = DateTime.now();
DateTime _d(int dayOffset) =>
    DateTime(_now.year, _now.month, _now.day + dayOffset).toUtc();

/// In force now, ends in 40 days.
final _old = AutoInsurancePolicy(
  id: 10,
  automobileId: 7,
  provider: 'Maple Mutual',
  policyNumber: 'P-1',
  effectiveDate: _d(-325),
  expiryDate: _d(40),
  premium: 1200,
  noteUuid: 'u-old',
);

/// Renewed early: starts when the old one ends.
final _new = AutoInsurancePolicy(
  id: 11,
  automobileId: 7,
  provider: 'Maple Mutual',
  policyNumber: 'P-1',
  effectiveDate: _d(40),
  expiryDate: _d(405),
  premium: 1300,
  noteUuid: 'u-new',
  renewal: const PolicyRenewal(fromUuid: 'u-old'),
);

class _Mode extends DataModeNotifier {
  @override
  DataMode build() => DataMode.local;
}

class _Autos extends AutomobilesState {
  @override
  Future<List<Automobile>> build() async => const [];
}

class _Repo implements IInsuranceRepository {
  _Repo(this.policies);
  final List<AutoInsurancePolicy> policies;
  final created = <AutoInsurancePolicy>[];
  @override
  Future<List<AutoInsurancePolicy>> getPolicies(int autoId) async => policies;
  @override
  Future<AutoInsurancePolicy> getPolicyById(int autoId, int id) async =>
      policies.firstWhere((p) => p.id == id);
  @override
  Future<AutoInsurancePolicy> createPolicy(
    int autoId,
    AutoInsurancePolicy p,
  ) async {
    created.add(p);
    return p;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _CarRepo implements IAutomobileRepository {
  @override
  Future<Automobile> getAutomobileById(int id) async =>
      Automobile(id: id, year: 2019, meterReading: 0, isActive: true);
  @override
  Future<void> updateAutomobile(int id, Automobile a) async {}
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Calendar implements ICalendarRepository {
  @override
  Future<CalendarEvent?> getEvent(String id) async => null;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

List<Override> _overrides(_Repo repo) => [
  dataModeProvider.overrideWith(_Mode.new),
  automobilesStateProvider.overrideWith(_Autos.new),
  insuranceRepositoryModeProvider.overrideWithValue(repo),
  insuranceRenewalServiceProvider.overrideWithValue(
    InsuranceRenewalService(
      insurance: () => repo,
      automobiles: _CarRepo.new,
      calendar: _Calendar.new,
      isCloudApi: () => false,
    ),
  ),
];

Future<void> _pumpList(WidgetTester tester, List<AutoInsurancePolicy> ps) =>
    tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(_Repo(ps)),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const InsurancePoliciesScreen(automobileId: 7),
        ),
      ),
    );

void main() {
  testWidgets('an unrenewed policy offers Renew', (tester) async {
    await _pumpList(tester, [_old]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('policy-renew-10')), findsOneWidget);
  });

  testWidgets('renewed early: the new term leads, the old one is still in '
      'force under Previous terms', (tester) async {
    await _pumpList(tester, [_old, _new]);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('policy-renew-11')), findsOneWidget);
    expect(find.byKey(const Key('policy-renew-10')), findsNothing);
    expect(find.byKey(const Key('policy-previous-terms-11')), findsOneWidget);
    expect(find.byKey(const Key('policy-renewed-10')), findsOneWidget);
    expect(find.textContaining('Starts '), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
  });

  testWidgets('Renew mode: filled from the old policy, saved as a linked '
      'new term with Undo', (tester) async {
    final repo = _Repo([_old]);
    final router = GoRouter(
      initialLocation: '/renew',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('list')),
          routes: [
            GoRoute(
              path: 'renew',
              builder: (_, _) => const InsurancePolicyFormScreen(
                automobileId: 7,
                renewFromId: 10,
              ),
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._overrides(repo),
          insurancePoliciesStateProvider.overrideWith(
            () => _FixedPolicies([_old]),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Renew policy'), findsOneWidget);
    expect(find.byKey(const Key('policy-renewing-line')), findsOneWidget);
    expect(find.text('Maple Mutual'), findsWidgets);
    expect(find.text('1200.00'), findsOneWidget);

    await tester.ensureVisible(find.text('Renew'));
    await tester.tap(find.text('Renew'));
    await tester.pumpAndSettle();

    final saved = repo.created.single;
    expect(saved.renewal!.fromUuid, 'u-old');
    expect(saved.effectiveDate, _old.expiryDate);
    expect(repo.policies.single.isActive, isTrue);
    expect(find.text('Policy renewed'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
  });
  testWidgets('a term past its expiry shows Expired; one still in force '
      'does not', (tester) async {
    final lapsed = AutoInsurancePolicy(
      id: 12,
      automobileId: 7,
      provider: 'Old Insurer',
      policyNumber: 'X-9',
      effectiveDate: _d(-500),
      expiryDate: _d(-135),
      premium: 900,
      noteUuid: 'u-lapsed',
    );
    await _pumpList(tester, [_old, lapsed]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('policy-expired-12')), findsOneWidget);
    expect(find.byKey(const Key('policy-expired-10')), findsNothing);
    expect(find.text('Expired'), findsOneWidget);
  });
}

class _FixedPolicies extends InsurancePoliciesState {
  _FixedPolicies(this.ps);
  final List<AutoInsurancePolicy> ps;
  @override
  Future<List<AutoInsurancePolicy>> build() async => ps;
}
