import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:go_router/go_router.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../data/i_health_case_repository.dart';
import '../../domain/health_case.dart';
import '../../states/health_cases_state.dart';
import '../widgets/health_cases_section.dart' show HealthCaseRow;

/// Every case: search by title, a chip per year, grouped by year newest
/// first, undated ones last.
class HealthCasesScreen extends ConsumerStatefulWidget {
  const HealthCasesScreen({super.key});

  @override
  ConsumerState<HealthCasesScreen> createState() => _HealthCasesScreenState();
}

/// The chip that is selected: null is All, 0 is "No date", else a year.
class _HealthCasesScreenState extends ConsumerState<HealthCasesScreen> {
  String _query = '';
  int? _year;

  static int _yearOf(HealthCase c) => c.date?.year ?? 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthCasesStateProvider);
    var error = async.error;
    // A failure in the repository provider reaches us wrapped.
    if (error is ProviderException) error = error.exception;
    final unavailable = error is HealthCasesCloudApiUnavailable;
    final all = async.value ?? const <HealthCase>[];
    final years = {for (final c in all) _yearOf(c)}.toList()
      ..sort((a, b) => a == 0 ? 1 : (b == 0 ? -1 : b.compareTo(a)));
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final c in all)
        if ((q.isEmpty || c.title.toLowerCase().contains(q)) &&
            (_year == null || _yearOf(c) == _year))
          c,
    ];
    // Open cases by year, then every closed case under one Closed header.
    final (:open, :closed) = splitCases(shown);
    final groups = [
      for (final y in years)
        if (open.any((c) => _yearOf(c) == y)) y,
    ];
    final theme = Theme.of(context);
    String yearLabel(int y) => y == 0 ? l.healthCasesNoDate : '$y';

    Widget chip(String key, String label, int? value) => Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        key: Key('health-cases-year-$key'),
        label: Text(label),
        selected: _year == value,
        onSelected: (_) => setState(() => _year = value),
      ),
    );

    return CommonScreenScaffold(
      maxContentWidth: 720,
      title: l.healthCasesTitle,
      actions: [
        if (!unavailable)
          HmmIconButton(
            key: const Key('health-cases-new'),
            icon: Icons.add,
            tooltip: l.healthCaseNew,
            onPressed: () => context.push('/health/cases/new'),
          ),
        const HelpButton(helpId: HelpId.healthCases),
      ],
      child: unavailable
          ? ListView(
              children: [
                ListTile(
                  key: const Key('health-cases-unavailable'),
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(l.healthCasesUnavailable),
                ),
              ],
            )
          : ListView(
              children: [
                TextField(
                  key: const Key('health-cases-search'),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: l.healthCasesSearch,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      chip('all', l.healthCasesAllYears, null),
                      for (final y in years)
                        chip(y == 0 ? 'none' : '$y', yearLabel(y), y),
                    ],
                  ),
                ),
                if (!async.hasValue && error == null)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  )
                else if (!async.hasValue)
                  ListTile(
                    key: const Key('health-cases-failed'),
                    leading: const Icon(Icons.error_outline),
                    title: Text(l.healthCaseLoadFailed),
                    subtitle: Text(l.healthTapToRetry),
                    onTap: () => ref.invalidate(healthCasesStateProvider),
                  )
                else if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text(l.healthCasesNone)),
                  ),
                for (final y in groups) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                    child: Text(
                      yearLabel(y),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  for (final c in open.where((c) => _yearOf(c) == y))
                    HealthCaseRow(c, keyPrefix: 'health-cases-case'),
                ],
                if (closed.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 24, 4, 4),
                    child: Text(
                      l.healthCaseClosedLabel,
                      key: const Key('health-cases-closed-header'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  for (final c in closed)
                    HealthCaseRow(c, keyPrefix: 'health-cases-case'),
                ],
              ],
            ),
    );
  }
}
