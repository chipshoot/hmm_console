import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/dashboard/domain/home_tiles.dart';
import 'package:hmm_console/features/health/data/i_health_card_repository.dart';
import 'package:hmm_console/features/health/domain/health_card.dart';
import 'package:hmm_console/features/health/presentation/screens/health_hub_screen.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

class _Repo implements IHealthCardRepository {
  _Repo(this.card);
  final HealthCard? card;
  @override
  Future<HealthCard?> getCard() async => card;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

final _today = DateUtils.dateOnly(DateTime.now());

Future<List<String>> _mount(
  WidgetTester t, {
  IHealthCardRepository Function()? repo,
}) async {
  final visited = <String>[];
  final router = GoRouter(
    initialLocation: '/health',
    routes: [
      GoRoute(path: '/health', builder: (_, _) => const HealthHubScreen()),
      GoRoute(
        path: '/glucose',
        builder: (_, s) {
          visited.add(s.uri.toString());
          return const Scaffold(body: Text('glucose'));
        },
      ),
      GoRoute(
        path: '/activity',
        builder: (_, s) {
          visited.add(s.uri.toString());
          return const Scaffold(body: Text('activity'));
        },
      ),
      GoRoute(
        path: '/health/card',
        builder: (_, _) => const Scaffold(body: Text('card')),
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        healthCardRepositoryModeProvider.overrideWith(
          (ref) => (repo ?? () => _Repo(null))(),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await t.pumpAndSettle();
  return visited;
}

void main() {
  testWidgets('no card yet: the row offers to add one', (t) async {
    await _mount(t);
    expect(
      find.descendant(
        of: find.byKey(const Key('health-hub-card')),
        matching: find.text('Add health card'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a card shows province, masked number and expiry', (t) async {
    await _mount(
      t,
      repo: () => _Repo(
        HealthCard(
          province: 'Ontario',
          number: '1234567890',
          expiryDate: DateTime(_today.year + 2, 5, 12),
        ),
      ),
    );
    expect(find.textContaining('Ontario'), findsOneWidget);
    expect(find.textContaining('•••••••890'), findsOneWidget);
    expect(find.textContaining('Expires '), findsOneWidget);
  });

  testWidgets('a past expiry reads Expired', (t) async {
    await _mount(
      t,
      repo: () => _Repo(
        HealthCard(
          number: '1234567890',
          expiryDate: _today.subtract(const Duration(days: 3)),
        ),
      ),
    );
    expect(find.text('Expired'), findsOneWidget);
  });

  testWidgets('Cloud API mode: the card row says unavailable', (t) async {
    await _mount(t, repo: () => throw const HealthCardCloudApiUnavailable());
    expect(find.text('Not available in Cloud API mode'), findsOneWidget);
  });

  testWidgets('glucose and activity open their logs', (t) async {
    final visited = await _mount(t);
    await t.tap(find.byKey(const Key('health-hub-glucose')));
    await t.pumpAndSettle();
    GoRouter.of(t.element(find.text('glucose'))).pop();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('health-hub-activity')));
    await t.pumpAndSettle();
    expect(visited, ['/glucose', '/activity?area=health']);
  });

  test('the dashboard has a Health tile and keeps Glucose and Activity', () {
    final routes = homeTiles.map((t) => t.route).toList();
    expect(routes, containsAll(['health', 'glucose', 'activity']));
  });
}
