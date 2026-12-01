import 'package:go_router/go_router.dart';

import '../../features/health/presentation/screens/health_card_edit_screen.dart';
import '../../features/health/presentation/screens/health_card_screen.dart';
import '../../features/health/presentation/screens/health_hub_screen.dart';
import '../../features/health/presentation/screens/health_notes_screen.dart';
import 'route_names.dart';

/// The health route subtree, spread into the app router. Kept standalone so
/// it can be mounted in a bare [GoRouter] under test.
final healthRoutes = <RouteBase>[
  GoRoute(
    path: '/health',
    name: RouterNames.health.name,
    builder: (context, state) => const HealthHubScreen(),
  ),
  GoRoute(
    path: '/health/card',
    name: RouterNames.healthCard.name,
    builder: (context, state) => const HealthCardScreen(),
    routes: [
      GoRoute(
        path: 'edit',
        name: RouterNames.healthCardEdit.name,
        builder: (context, state) => HealthCardEditScreen(
          renew: state.uri.queryParameters['renew'] == '1',
        ),
      ),
    ],
  ),
  GoRoute(
    path: '/health/notes',
    name: RouterNames.healthNotes.name,
    builder: (context, state) => const HealthNotesScreen(),
  ),
];
