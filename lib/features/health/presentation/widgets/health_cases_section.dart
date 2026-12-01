import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../notes/data/subsystem_anchor.dart';
import '../../../notes/states/attached_notes_state.dart';
import '../../data/i_health_case_repository.dart';
import '../../domain/health_case.dart';
import '../../states/health_cases_state.dart';

/// The hub's "Notes & cases" section: general health notes, then the cases,
/// newest first, each with its note count.
class HealthCasesSection extends ConsumerWidget {
  const HealthCasesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthCasesStateProvider);
    var error = async.error;
    // A failure in the repository provider reaches us wrapped.
    if (error is ProviderException) error = error.exception;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        l.healthNotesSection,
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
    if (error is HealthCasesCloudApiUnavailable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          ListTile(
            key: const Key('health-hub-cases-unavailable'),
            leading: const Icon(Icons.folder_outlined),
            title: Text(l.healthCasesUnavailable),
          ),
        ],
      );
    }
    final cases = async.value ?? const <HealthCase>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const _HealthNotesRow(),
        ListTile(
          key: const Key('health-hub-new-case'),
          leading: const Icon(Icons.create_new_folder_outlined),
          title: Text(l.healthCaseNew),
          onTap: () => context.push('/health/cases/new'),
        ),
        if (error != null && async.value == null)
          ListTile(
            title: Text(l.healthCaseLoadFailed),
            onTap: () => ref.invalidate(healthCasesStateProvider),
          ),
        for (final c in cases) _CaseRow(c),
      ],
    );
  }
}

class _HealthNotesRow extends ConsumerWidget {
  const _HealthNotesRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final anchorId = ref.watch(healthAnchorProvider).value?.id;
    final count = anchorId == null
        ? null
        : ref.watch(attachedNotesProvider(anchorId)).value?.length;
    return ListTile(
      key: const Key('health-hub-notes'),
      leading: const Icon(Icons.sticky_note_2_outlined),
      title: Text(l.healthNotesTitle),
      trailing: _CountChevron(count),
      onTap: () => context.push('/health/notes'),
    );
  }
}

class _CaseRow extends ConsumerWidget {
  const _CaseRow(this.c);
  final HealthCase c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(attachedNotesProvider(c.id!)).value?.length;
    return ListTile(
      key: Key('health-hub-case-${c.id}'),
      leading: const Icon(Icons.folder_outlined),
      title: Text(c.title),
      subtitle: c.date == null
          ? null
          : Text(DateFormat.yMMMd().format(c.date!)),
      trailing: _CountChevron(count),
      onTap: () => context.push('/health/cases/${c.id}'),
    );
  }
}

class _CountChevron extends StatelessWidget {
  const _CountChevron(this.count);
  final int? count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (count != null) Text('$count'),
      const Icon(Icons.chevron_right),
    ],
  );
}
