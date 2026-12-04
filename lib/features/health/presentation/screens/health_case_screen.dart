import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/adaptive_icon.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../contacts/domain/contact_duplicates.dart';
import '../../../contacts/states/contact_duplicates_state.dart';
import '../../../contacts/states/contacts_state.dart';
import '../../../notes/presentation/widgets/attached_notes_section.dart';
import '../../../notes/states/attached_notes_state.dart';
import '../../domain/health_case.dart';
import '../../domain/health_appointment.dart';
import '../../states/health_appointments_state.dart';
import '../../states/health_cases_state.dart';
import '../widgets/health_appointments_section.dart' show HealthAppointmentRow;
import '../widgets/health_case_readings_card.dart';

const _k = 'health-case';

/// One case: its details, glucose readings, appointments, documents and
/// the notes attached to it.
class HealthCaseScreen extends ConsumerWidget {
  const HealthCaseScreen({super.key, required this.caseId});

  final int caseId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final count = (await ref.read(attachedNotesProvider(caseId).future)).length;
    if (!context.mounted) return;
    final ok = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(l.healthCaseDelete),
        content: Text(l.healthCaseDeleteBody(count)),
        actions: [
          adaptiveAction(
            context: ctx,
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          adaptiveAction(
            key: const Key('$_k-delete-confirm'),
            context: ctx,
            destructive: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.healthCaseDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(healthCasesStateProvider.notifier).delete(caseId);
    } catch (e) {
      // Type only: the error text can quote stored data.
      debugPrint('Health case delete failed (${e.runtimeType})');
      messenger.showSnackBar(SnackBar(content: Text(l.healthCaseDeleteFailed)));
      return;
    }
    if (router.canPop()) router.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthCaseProvider(caseId));
    final c = async.value;
    return CommonScreenScaffold(
      maxContentWidth: 720,
      title: c?.title ?? l.helpHealthCaseTitle,
      actions: [
        if (c != null) ...[
          HmmIconButton(
            key: const Key('$_k-edit'),
            icon: Icons.edit_outlined,
            tooltip: l.healthCaseEdit,
            onPressed: () => context.push('/health/cases/$caseId/edit'),
          ),
          HmmIconButton(
            key: const Key('$_k-delete'),
            icon: Icons.delete_outline,
            tooltip: l.healthCaseDelete,
            onPressed: () => _delete(context, ref),
          ),
        ],
        const HelpButton(helpId: HelpId.healthCase),
      ],
      child: !async.hasValue
          ? const Center(child: CircularProgressIndicator.adaptive())
          : c == null
          ? Center(child: Text(l.healthCaseNotFound))
          : _Body(c),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body(this.c);
  final HealthCase c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // A doctor merged into another card follows the merge, as appointments do.
    final storedDoctor = c.doctorContactId;
    final doctorId = storedDoctor == null
        ? null
        : followMerges(
            storedDoctor,
            ref.watch(contactMergeAliasesProvider).value ?? const {},
          );
    final doctor = doctorId == null
        ? null
        : ref
              .watch(contactsStateProvider)
              .value
              ?.where((x) => x.id == doctorId)
              .firstOrNull;
    return ListView(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            c.title,
            key: const Key('$_k-title'),
            style: theme.textTheme.titleLarge,
          ),
          subtitle: c.date == null
              ? null
              : Text(
                  DateFormat.yMMMd().format(c.date!),
                  key: const Key('$_k-date'),
                ),
          trailing: c.closed
              ? Chip(
                  key: const Key('$_k-closed'),
                  avatar: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(l.healthCaseClosedLabel),
                  visualDensity: VisualDensity.compact,
                )
              : null,
        ),
        if (c.summary case final summary?)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              summary,
              key: const Key('$_k-summary'),
              style: theme.textTheme.bodyLarge,
            ),
          ),
        if (doctor != null)
          ListTile(
            key: const Key('$_k-doctor'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.medical_services_outlined),
            title: Text(doctor.displayName),
            subtitle: Text(l.healthCaseDoctorLabel),
            trailing: Icon(
              adaptiveIcon(
                context,
                material: Icons.chevron_right,
                apple: CupertinoIcons.chevron_right,
              ),
              semanticLabel: l.healthCaseDoctorOpen,
            ),
            onTap: () => context.push('/contacts/${doctor.id}'),
          ),
        HealthCaseReadingsCard(healthCase: c),
        _CaseAppointments(caseId: c.id!),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: FilledButton.icon(
            key: const Key('$_k-new-note'),
            icon: const Icon(Icons.add),
            label: Text(l.healthCaseNewNote),
            onPressed: () async {
              await context.push('/notes/new?parent=${c.id}');
              ref.invalidate(attachedNotesProvider(c.id!));
            },
          ),
        ),
        AttachedNotesSection(
          parentId: c.id!,
          title: l.healthNotesTitle,
          showAdd: false,
          // The note's photo shows in its row, so the case needs no separate
          // list of pictures.
          richRows: true,
        ),
      ],
    );
  }
}

/// A dialog action that looks right on each platform.
Widget adaptiveAction({
  Key? key,
  required BuildContext context,
  required VoidCallback onPressed,
  required Widget child,
  bool destructive = false,
}) {
  final platform = Theme.of(context).platform;
  if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
    return CupertinoDialogAction(
      key: key,
      onPressed: onPressed,
      isDestructiveAction: destructive,
      child: child,
    );
  }
  return TextButton(key: key, onPressed: onPressed, child: child);
}

/// The case's appointments, upcoming then past, with New appointment (linked
/// to this case).
class _CaseAppointments extends ConsumerWidget {
  const _CaseAppointments({required this.caseId});
  final int caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final list = switch (ref.watch(caseAppointmentsProvider(caseId))) {
      AsyncData(:final value) => value,
      _ => const <HealthAppointment>[],
    };
    final now = DateTime.now();
    final rows = [...upcomingOf(list, now), ...pastOf(list, now)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.healthAppointmentsTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(
              key: const Key('$_k-new-appointment'),
              onPressed: () => context.push(
                '/calendar/event/new?kind=appointment&case=$caseId',
              ),
              child: Text('+ ${l.healthAppointmentsNew}'),
            ),
          ],
        ),
        for (final a in rows) HealthAppointmentRow(a),
      ],
    );
  }
}
