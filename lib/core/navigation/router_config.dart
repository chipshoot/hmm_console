import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/doc_scan/presentation/scan_profiles_screen.dart';
import 'package:hmm_console/core/navigation/cheatsheet_routes.dart';
import 'package:hmm_console/core/navigation/activity_routes.dart';
import 'package:hmm_console/core/navigation/glucose_routes.dart';
import 'package:hmm_console/core/navigation/calendar_routes.dart';
import 'package:hmm_console/core/navigation/contact_routes.dart';
import 'package:hmm_console/core/navigation/login_gate.dart';
import 'package:hmm_console/core/navigation/onboarding_redirect.dart';
import 'package:hmm_console/core/navigation/route_names.dart';
import 'package:hmm_console/core/settings/settings_controller.dart';
import 'package:hmm_console/features/auth/presentation/presentation.dart';
import 'package:hmm_console/features/dashboard/presentation/presentation.dart';
import 'package:hmm_console/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:hmm_console/features/onboarding/providers/onboarding_provider.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/insurance_policies_screen.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/vehicle_notes_screen.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/insurance_policy_form_screen.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/scheduled_service_form_screen.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/scheduled_services_screen.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/service_record_form_screen.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/service_records_screen.dart';
import 'package:hmm_console/features/gas_log/presentation/screens/automobile_create_screen.dart';
import 'package:hmm_console/features/gas_log/presentation/screens/automobile_edit_screen.dart';
import 'package:hmm_console/features/gas_log/presentation/screens/automobile_management_screen.dart';
import 'package:hmm_console/features/automobile_records/presentation/screens/automobile_hub_screen.dart';
import 'package:hmm_console/features/gas_log/presentation/screens/gas_log_form_screen.dart';
import 'package:hmm_console/features/gas_log/presentation/screens/gas_log_list_screen.dart';
import 'package:hmm_console/features/gas_log/presentation/screens/gas_station_management_screen.dart';
import 'package:hmm_console/features/notes/presentation/screens/note_detail_screen.dart';
import 'package:hmm_console/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:hmm_console/features/notes/presentation/screens/notes_shell_screen.dart';
import 'package:hmm_console/features/notes/presentation/screens/raw_content_screen.dart';
import 'package:hmm_console/features/notes/presentation/screens/manage_tags_screen.dart';
import 'package:hmm_console/features/notes/presentation/screens/recently_deleted_screen.dart';
import 'package:hmm_console/features/notes/presentation/screens/subsystems_screen.dart';
import 'package:hmm_console/features/notes/presentation/screens/subsystem_notes_screen.dart';
import 'package:hmm_console/features/launcher/presentation/launcher_search_screen.dart';
import 'package:hmm_console/features/launcher/presentation/launcher_manage_screen.dart';
import 'package:hmm_console/features/settings/presentation/screens/settings_screen.dart';
import 'package:hmm_console/features/settings/presentation/screens/ai_provider_edit_screen.dart';
import 'package:hmm_console/features/settings/presentation/screens/ai_providers_screen.dart';
import 'package:hmm_console/features/settings/presentation/screens/home_screen_settings_screen.dart';
import 'package:hmm_console/features/settings/presentation/screens/video_storage_screen.dart';
import 'driver_licence_routes.dart';
import 'health_routes.dart';

/// Shared with `HomeSyncOverlay`/`SyncPill` (mounted above the router in
/// `main.dart`'s `MaterialApp.router(builder: ...)`) so they can show
/// dialogs/bottom sheets via `rootNavigatorKey.currentContext` — their own
/// `BuildContext` has no `Navigator` ancestor (see Finding 5 in
/// `docs/superpowers/plans/2026-07-15-sync-safety-phase1.md`).
final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerConfig = Provider<GoRouter>(
  (ref) => GoRouter(
    navigatorKey: rootNavigatorKey,
    redirect: (context, state) {
      // Mode-aware login gate: only cloudApi needs a Hmm sign-in. Watch the
      // single bool, never the auth stream or the data mode directly — a
      // sign-in in local / cloudStorage must not rebuild the router (see
      // the settings note below for why a rebuild is harmful). In cloudApi
      // the bool flips on sign-in, the router rebuilds at initialLocation,
      // and that is what takes the user home.
      final isAuthPath = state.fullPath?.startsWith('/auth') ?? false;
      final gate = authGateRedirect(
        loginRequired: ref.watch(loginRequiredProvider),
        isAuthPath: isAuthPath,
      );
      if (gate != null) return gate;
      // Phase E onboarding gate: a user who hasn't picked a path yet (new
      // install / migrating from another device) gets routed to the
      // onboarding screen before they can reach the dashboard. The screen
      // marks the flag itself and goes home on either branch.
      //
      // The settingsLoaded gate is load-bearing: the flag is read
      // asynchronously from SharedPreferences, and deciding before it
      // arrives treated every returning user as new — setup on every
      // launch. See onboardingRedirect's doc comment.
      //
      // Watch only the loaded flag, never the settings value. These
      // ref.watch calls register dependencies on the router PROVIDER, and
      // main.dart hands MaterialApp.router whatever it emits — so a
      // dependency on the whole blob turned every settings write (e.g. the
      // notes filter recording its usage) into a brand-new GoRouter, which
      // starts at initialLocation and threw the user back to the dashboard.
      return onboardingRedirect(
        settingsLoaded: ref.watch(settingsProvider.select((s) => s.hasValue)),
        onboardingCompleted: ref.watch(onboardingCompletedProvider),
        isOnboardingPath: state.fullPath == '/onboarding',
        isAuthPath: isAuthPath,
      );
    },
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: RouterNames.dashboard.name,
        builder: (context, state) => DashboardScreen(),
      ),
      GoRoute(
        path: '/auth',
        name: RouterNames.login.name,
        builder: (context, state) => LoginScreen(),
        routes: [
          GoRoute(
            path: 'register',
            name: RouterNames.register.name,
            builder: (context, state) => RegisterScreen(),
          ),
          GoRoute(
            path: 'forgot-password',
            name: RouterNames.forgotPassword.name,
            builder: (context, state) => const ForgotPasswordScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/onboarding',
        name: RouterNames.onboarding.name,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/automobiles',
        name: RouterNames.automobileSelector.name,
        builder: (context, state) => const AutomobileHubScreen(),
        routes: [
          GoRoute(
            path: 'manage',
            name: RouterNames.automobileManagement.name,
            builder: (context, state) => const AutomobileManagementScreen(),
            routes: [
              GoRoute(
                path: 'new',
                name: RouterNames.automobileCreate.name,
                builder: (context, state) => const AutomobileCreateScreen(),
              ),
              GoRoute(
                path: ':id/edit',
                name: RouterNames.automobileEdit.name,
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return AutomobileEditScreen(automobileId: id);
                },
              ),
              GoRoute(
                path: ':id/insurance',
                name: RouterNames.insurancePolicies.name,
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return InsurancePoliciesScreen(automobileId: id);
                },
                routes: [
                  GoRoute(
                    path: 'new',
                    name: RouterNames.insurancePolicyCreate.name,
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return InsurancePolicyFormScreen(automobileId: id);
                    },
                  ),
                  GoRoute(
                    path: ':policyId/edit',
                    name: RouterNames.insurancePolicyEdit.name,
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      final policyId = int.parse(
                        state.pathParameters['policyId']!,
                      );
                      return InsurancePolicyFormScreen(
                        automobileId: id,
                        policyId: policyId,
                      );
                    },
                  ),
                  GoRoute(
                    path: ':policyId/renew',
                    name: RouterNames.insurancePolicyRenew.name,
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      final policyId = int.parse(
                        state.pathParameters['policyId']!,
                      );
                      return InsurancePolicyFormScreen(
                        automobileId: id,
                        renewFromId: policyId,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: ':id/services',
                name: RouterNames.serviceRecords.name,
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return ServiceRecordsScreen(automobileId: id);
                },
                routes: [
                  GoRoute(
                    path: 'new',
                    name: RouterNames.serviceRecordCreate.name,
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return ServiceRecordFormScreen(automobileId: id);
                    },
                  ),
                  GoRoute(
                    path: ':recordId/edit',
                    name: RouterNames.serviceRecordEdit.name,
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      final recordId = int.parse(
                        state.pathParameters['recordId']!,
                      );
                      return ServiceRecordFormScreen(
                        automobileId: id,
                        recordId: recordId,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: ':id/scheduled-services',
                name: RouterNames.scheduledServices.name,
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return ScheduledServicesScreen(automobileId: id);
                },
                routes: [
                  GoRoute(
                    path: 'new',
                    name: RouterNames.scheduledServiceCreate.name,
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return ScheduledServiceFormScreen(automobileId: id);
                    },
                  ),
                  GoRoute(
                    path: ':scheduleId/edit',
                    name: RouterNames.scheduledServiceEdit.name,
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      final scheduleId = int.parse(
                        state.pathParameters['scheduleId']!,
                      );
                      return ScheduledServiceFormScreen(
                        automobileId: id,
                        scheduleId: scheduleId,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: ':id/notes',
                name: RouterNames.vehicleNotes.name,
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return VehicleNotesScreen(automobileId: id);
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/gas-stations',
        name: RouterNames.gasStationManagement.name,
        builder: (context, state) => const GasStationManagementScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: RouterNames.settings.name,
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'videos',
            name: RouterNames.videoStorage.name,
            builder: (context, state) => const VideoStorageScreen(),
          ),
          GoRoute(
            path: 'scan-profiles',
            name: RouterNames.scanProfiles.name,
            builder: (context, state) => const ScanProfilesScreen(),
          ),
          GoRoute(
            path: 'ai',
            name: RouterNames.aiProviders.name,
            builder: (context, state) => const AiProvidersScreen(),
            routes: [
              GoRoute(
                path: 'new',
                name: RouterNames.aiProviderNew.name,
                builder: (context, state) => const AiProviderEditScreen(),
              ),
              GoRoute(
                path: ':id',
                name: RouterNames.aiProviderEdit.name,
                builder: (context, state) =>
                    AiProviderEditScreen(engineId: state.pathParameters['id']),
              ),
            ],
          ),
          GoRoute(
            path: 'home-screen',
            name: RouterNames.homeScreenSettings.name,
            builder: (context, state) => const HomeScreenSettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/launcher',
        name: RouterNames.launcherSearch.name,
        builder: (context, state) => const LauncherSearchScreen(),
      ),
      GoRoute(
        path: '/launcher/manage',
        name: RouterNames.launcherManage.name,
        builder: (context, state) => const LauncherManageScreen(),
      ),
      GoRoute(
        path: '/gas-logs',
        name: RouterNames.gasLogList.name,
        builder: (context, state) => const GasLogListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            name: RouterNames.gasLogForm.name,
            builder: (context, state) => const GasLogFormScreen(),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return GasLogFormScreen(gasLogId: id);
            },
          ),
        ],
      ),
      ...cheatsheetRoutes,
      ...contactRoutes,
      ...calendarRoutes,
      ...activityRoutes,
      ...glucoseRoutes,
      ...driverLicenceRoutes,
      ...healthRoutes,
      GoRoute(
        path: '/notes',
        name: RouterNames.notesList.name,
        builder: (context, state) => const NotesShellScreen(),
        routes: [
          GoRoute(
            path: 'new',
            name: RouterNames.noteCreate.name,
            builder: (context, state) {
              final p = state.uri.queryParameters['parent'];
              return NoteEditorScreen(
                presetParentId: p == null ? null : int.tryParse(p),
              );
            },
          ),
          GoRoute(
            path: 'subsystems',
            name: RouterNames.subsystems.name,
            builder: (context, state) => const SubsystemsScreen(),
            routes: [
              GoRoute(
                path: ':anchorId',
                name: RouterNames.subsystemNotes.name,
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['anchorId']!);
                  final name = state.uri.queryParameters['name'] ?? 'Subsystem';
                  return SubsystemNotesScreen(anchorId: id, anchorName: name);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'deleted',
            name: RouterNames.notesRecentlyDeleted.name,
            builder: (context, state) => const RecentlyDeletedScreen(),
          ),
          GoRoute(
            path: 'tags',
            name: RouterNames.notesManageTags.name,
            builder: (_, _) => const ManageTagsScreen(),
          ),
          GoRoute(
            path: ':id',
            name: RouterNames.noteDetail.name,
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return NoteDetailScreen(noteId: id);
            },
            routes: [
              GoRoute(
                path: 'edit',
                name: RouterNames.noteEdit.name,
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return NoteEditorScreen(noteId: id);
                },
              ),
              GoRoute(
                path: 'raw',
                name: RouterNames.noteRaw.name,
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return RawContentScreen(noteId: id);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  ),
);
