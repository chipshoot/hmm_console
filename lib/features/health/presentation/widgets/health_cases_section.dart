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

const _hubCases = 3;

/// The hub's "Notes & cases" section: general health notes, then the open
/// cases, newest first, each with its note count.
class HealthCasesSection extends ConsumerWidget {
  const HealthCasesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthCasesStateProvider);
    var error = async.error;
    // A failure in the repository provider reaches us wrapped.
    if (error is ProviderException) error = error.exception;
    final unavailable = error is HealthCasesCloudApiUnavailable;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.healthNotesSection,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (!unavailable)
            TextButton(
              key: const Key('health-hub-new-case'),
              onPressed: () => context.push('/health/cases/new'),
              child: Text('+ ${l.healthCaseNew}'),
            ),
        ],
      ),
    );
    if (unavailable) {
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
    // Closed cases are finished: the hub shows open ones; All lists both.
    final open = splitCases(cases).open;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const _HealthNotesRow(),
        if (error != null && async.value == null)
          ListTile(
            title: Text(l.healthCaseLoadFailed),
            onTap: () => ref.invalidate(healthCasesStateProvider),
          ),
        // The newest few; the rest are one tap away, so the hub stays short.
        for (final c in open.take(_hubCases)) HealthCaseRow(c),
        if (cases.length > open.take(_hubCases).length)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              key: const Key('health-hub-all-cases'),
              onPressed: () => context.push('/health/cases'),
              child: Text('${l.healthCasesAll(cases.length)} ›'),
            ),
          ),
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

/// A case row: title, date and note count; opens the case.
class HealthCaseRow extends ConsumerWidget {
  const HealthCaseRow(this.c, {super.key, this.keyPrefix = 'health-hub-case'});
  final String keyPrefix;
  final HealthCase c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(attachedNotesProvider(c.id!)).value?.length;
    final l = AppLocalizations.of(context);
    final date = c.date == null ? null : DateFormat.yMMMd().format(c.date!);
    return ListTile(
      key: Key('$keyPrefix-${c.id}'),
      leading: Icon(
        c.closed ? Icons.check_circle_outline : Icons.folder_outlined,
      ),
      title: Text(c.title),
      subtitle: c.closed
          ? Text(
              [?date, l.healthCaseClosedLabel].join(' · '),
              key: Key('health-case-row-closed-${c.id}'),
            )
          : date == null
          ? null
          : Text(date),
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
