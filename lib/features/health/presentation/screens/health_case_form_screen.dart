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
import '../../../contacts/domain/contact_hubs.dart';
import '../../../contacts/domain/entities/contact.dart';
import '../../../contacts/states/contact_duplicates_state.dart';
import '../../../contacts/states/contacts_state.dart';
import '../../../glucose/domain/glucose_report.dart';
import '../../domain/health_case.dart';
import '../../states/health_cases_state.dart';
import '../widgets/health_doctor_picker.dart';

const _k = 'health-case-form';

/// New case (no [caseId]) or edit an existing one: title, date, summary,
/// doctor, glucose readings period and Closed.
class HealthCaseFormScreen extends ConsumerStatefulWidget {
  const HealthCaseFormScreen({super.key, this.caseId});

  final int? caseId;

  @override
  ConsumerState<HealthCaseFormScreen> createState() =>
      _HealthCaseFormScreenState();
}

class _HealthCaseFormScreenState extends ConsumerState<HealthCaseFormScreen> {
  final _title = TextEditingController();
  final _summary = TextEditingController();
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  String? _doctorId;
  DateTime? _from;
  DateTime? _to;
  bool _closed = false;
  HealthCase? _loaded;
  bool _seeded = false;
  bool _saving = false;
  String? _titleError;

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    super.dispose();
  }

  void _seed(HealthCase? c) {
    if (_seeded || c == null) return;
    _seeded = true;
    _loaded = c;
    _title.text = c.title;
    if (c.date != null) _date = c.date!;
    _summary.text = c.summary ?? '';
    _doctorId = c.doctorContactId;
    _from = c.readingsFrom;
    _to = c.readingsTo;
    _closed = c.closed;
  }

  bool get _isApple {
    final p = Theme.of(context).platform;
    return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
  }

  /// The chosen doctor, following a merge of their card.
  String? get _resolvedDoctorId {
    final id = _doctorId;
    if (id == null) return null;
    return followMerges(
      id,
      ref.read(contactMergeAliasesProvider).value ?? const {},
    );
  }

  Future<void> _pickDoctor(List<Contact> all) async {
    final doctors = [
      for (final c in all)
        if (isOnHub(c, 'health')) c,
    ]..sort((a, b) => a.displayName.compareTo(b.displayName));
    final picked = await showHealthDoctorPicker(
      context,
      doctors,
      current: _resolvedDoctorId,
    );
    if (picked == null || !mounted) return;
    setState(() => _doctorId = picked.isEmpty ? null : picked);
  }

  /// The stored period when the picker can show it; a period synced from
  /// elsewhere may lie outside [first]–[last], which the picker rejects.
  DateTimeRange? _initialRange(DateTime first, DateTime last) {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return null;
    if (from.isBefore(first) || to.isAfter(last)) return null;
    return DateTimeRange(start: from, end: to);
  }

  Future<void> _pickPeriod() async {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 5, today.month, today.day),
      lastDate: today,
      initialDateRange: _initialRange(
        DateTime(today.year - 5, today.month, today.day),
        today,
      ),
    );
    if (picked == null || !mounted) return;
    final w = customReportWindow(picked.start, picked.end, now);
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    setState(() {
      _from = local(w.firstDay);
      _to = local(w.lastDay);
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = DateUtils.dateOnly(picked));
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = l.healthCaseTitleRequired);
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(healthCasesStateProvider.notifier);
    try {
      final summary = _summary.text.trim();
      final c = (_loaded ?? HealthCase(title: title))
          .copyWith(
            title: title,
            date: _date,
            summary: summary.isEmpty ? null : summary,
            doctorContactId: _resolvedDoctorId,
            readingsFrom: _from,
            readingsTo: _to,
          )
          .withClosed(_closed, DateTime.now());
      if (_loaded == null) {
        await notifier.create(c);
      } else {
        await notifier.save(c);
      }
      if (mounted && router.canPop()) router.pop();
    } catch (e) {
      // Type only: the error text can quote stored data.
      debugPrint('Health case save failed (${e.runtimeType})');
      messenger.showSnackBar(SnackBar(content: Text(l.healthCaseSaveFailed)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _doctorRow(AppLocalizations l) {
    final all = ref.watch(contactsStateProvider).value ?? const <Contact>[];
    ref.watch(contactMergeAliasesProvider);
    final doctorId = _resolvedDoctorId;
    final doctor = all.where((c) => c.id == doctorId).firstOrNull;
    return ListTile(
      key: const Key('$_k-doctor'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.medical_services_outlined),
      title: Text(l.healthCaseDoctorLabel),
      subtitle: Text(doctor?.displayName ?? l.healthCaseDoctorNone),
      trailing: Icon(
        adaptiveIcon(
          context,
          material: Icons.chevron_right,
          apple: CupertinoIcons.chevron_right,
        ),
      ),
      onTap: () => _pickDoctor(all),
    );
  }

  Widget _periodRow(AppLocalizations l) {
    final locale = Localizations.localeOf(context).toString();
    final from = _from;
    final to = _to;
    final text = from == null || to == null
        ? l.healthCaseReadingsNone
        : l.glucoseReportPeriodRange(
            DateFormat.MMMd(locale).format(from),
            DateFormat.yMMMd(locale).format(to),
            to.difference(from).inDays + 1,
          );
    return ListTile(
      key: const Key('$_k-period'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.date_range),
      title: Text(l.healthCaseReadingsLabel),
      subtitle: Text(text),
      trailing: from == null
          ? null
          : HmmIconButton(
              key: const Key('$_k-period-clear'),
              icon: adaptiveIcon(
                context,
                material: Icons.clear,
                apple: CupertinoIcons.clear_circled,
              ),
              tooltip: l.healthCaseReadingsClear,
              onPressed: () => setState(() => _from = _to = null),
            ),
      onTap: _pickPeriod,
    );
  }

  Widget _closedRow(AppLocalizations l) {
    void toggle(bool v) => setState(() => _closed = v);
    final title = Text(l.healthCaseClosedLabel);
    final hint = Text(l.healthCaseClosedHint);
    if (_isApple) {
      return ListTile(
        key: const Key('$_k-closed'),
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.check_circle_outline),
        title: title,
        subtitle: hint,
        trailing: CupertinoSwitch(value: _closed, onChanged: toggle),
        onTap: () => toggle(!_closed),
      );
    }
    return SwitchListTile(
      key: const Key('$_k-closed'),
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.check_circle_outline),
      title: title,
      subtitle: hint,
      value: _closed,
      onChanged: toggle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final id = widget.caseId;
    if (id != null) {
      final async = ref.watch(healthCaseProvider(id));
      if (async.hasValue) _seed(async.value);
      if (!async.hasValue) {
        return CommonScreenScaffold(
          maxContentWidth: 720,
          title: l.healthCaseEdit,
          child: const Center(child: CircularProgressIndicator.adaptive()),
        );
      }
      if (async.value == null) {
        return CommonScreenScaffold(
          maxContentWidth: 720,
          title: l.healthCaseEdit,
          child: Center(child: Text(l.healthCaseNotFound)),
        );
      }
    }
    return CommonScreenScaffold(
      maxContentWidth: 720,
      title: id == null ? l.healthCaseNew : l.healthCaseEdit,
      actions: const [HelpButton(helpId: HelpId.healthCaseEdit)],
      child: ListView(
        children: [
          TextField(
            key: const Key('$_k-title'),
            controller: _title,
            autofocus: id == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l.healthCaseTitleLabel,
              errorText: _titleError,
            ),
            onChanged: (_) {
              if (_titleError != null) setState(() => _titleError = null);
            },
          ),
          ListTile(
            key: const Key('$_k-date'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.healthCaseDateLabel),
            subtitle: Text(DateFormat.yMMMd().format(_date)),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: _pickDate,
          ),
          TextField(
            key: const Key('$_k-summary'),
            controller: _summary,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l.healthCaseSummaryLabel,
              prefixIcon: const Icon(Icons.notes),
            ),
          ),
          _doctorRow(l),
          _periodRow(l),
          _closedRow(l),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('$_k-save'),
            onPressed: _saving ? null : _save,
            child: Text(MaterialLocalizations.of(context).saveButtonLabel),
          ),
        ],
      ),
    );
  }
}
