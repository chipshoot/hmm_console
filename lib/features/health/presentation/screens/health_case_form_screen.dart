import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/health_case.dart';
import '../../states/health_cases_state.dart';

const _k = 'health-case-form';

/// New case (no [caseId]) or edit an existing one: a title and a date.
class HealthCaseFormScreen extends ConsumerStatefulWidget {
  const HealthCaseFormScreen({super.key, this.caseId});

  final int? caseId;

  @override
  ConsumerState<HealthCaseFormScreen> createState() =>
      _HealthCaseFormScreenState();
}

class _HealthCaseFormScreenState extends ConsumerState<HealthCaseFormScreen> {
  final _title = TextEditingController();
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  HealthCase? _loaded;
  bool _seeded = false;
  bool _saving = false;
  String? _titleError;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _seed(HealthCase? c) {
    if (_seeded || c == null) return;
    _seeded = true;
    _loaded = c;
    _title.text = c.title;
    if (c.date != null) _date = c.date!;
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
      final loaded = _loaded;
      if (loaded == null) {
        await notifier.create(title, _date);
      } else {
        await notifier.save(loaded.copyWith(title: title, date: _date));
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
