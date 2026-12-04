import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/settings/settings_controller.dart';
import '../../../../core/widgets/adaptive_icon.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../core/widgets/wide_layout.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../contract/glucose_errors.dart';
import '../../domain/glucose_range.dart';
import '../../domain/glucose_report.dart';
import '../../domain/glucose_trends.dart';
import '../../domain/glucose_units.dart';
import '../../states/glucose_list_state.dart';
import '../../states/glucose_report_state.dart';
import '../widgets/glucose_cloud_api_message.dart';
import '../widgets/glucose_row.dart';
import '../widgets/glucose_trend_widgets.dart';

/// Each report language named in its own script, so it can be found
/// whatever language the app is in.
String _languageName(Locale l) => switch (l.languageCode) {
  'en' => 'English',
  'zh' => '中文',
  _ => l.toLanguageTag(),
};

String _num(num v, GlucoseUnit u) =>
    u == GlucoseUnit.mmoll ? v.toStringAsFixed(1) : v.round().toString();

/// A read-only glucose report laid out like a printed document, to show a
/// doctor. Nothing inside the white sheet reacts to touch.
class GlucoseReportScreen extends ConsumerStatefulWidget {
  const GlucoseReportScreen({super.key, this.initialWindow});

  /// Opens on this custom window instead of 1 month (a health case's
  /// readings period, via `/glucose/report?from=…&to=…`).
  final TrendWindow? initialWindow;

  @override
  ConsumerState<GlucoseReportScreen> createState() =>
      _GlucoseReportScreenState();
}

class _GlucoseReportScreenState extends ConsumerState<GlucoseReportScreen> {
  GlucoseReportPreset? _preset = GlucoseReportPreset.month;
  TrendWindow? _custom;

  @override
  void initState() {
    super.initState();
    if (widget.initialWindow != null) {
      _preset = null;
      _custom = widget.initialWindow;
    }
  }

  bool get _isApple {
    final p = Theme.of(context).platform;
    return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
  }

  TrendWindow _window(DateTime now) =>
      _preset == null ? _custom! : reportPresetWindow(_preset!, now);

  Future<void> _pickCustom(DateTime now, TrendWindow current) async {
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5, now.month, now.day),
      lastDate: local(now),
      initialDateRange: DateTimeRange(
        start: local(current.firstDay),
        end: local(current.lastDay),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _preset = null;
      _custom = customReportWindow(picked.start, picked.end, now);
    });
  }

  Widget _picker(AppLocalizations l, DateTime now, TrendWindow current) {
    String label(GlucoseReportPreset p) => switch (p) {
      GlucoseReportPreset.twoWeeks => l.glucoseReportPeriodTwoWeeks,
      GlucoseReportPreset.month => l.glucoseReportPeriodMonth,
      GlucoseReportPreset.quarter => l.glucoseReportPeriodQuarter,
    };
    Widget text(GlucoseReportPreset p) =>
        Text(label(p), key: Key('glucose-report-period-${p.name}'));
    void pick(GlucoseReportPreset? p) {
      if (p != null && p != _preset) setState(() => _preset = p);
    }

    // Custom is its own button, so tapping it again re-opens the picker.
    final custom = TextButton(
      onPressed: () => _pickCustom(now, current),
      child: Text(
        l.glucoseReportPeriodCustom,
        key: const Key('glucose-report-period-custom'),
        style: _preset == null
            ? const TextStyle(fontWeight: FontWeight.w700)
            : null,
      ),
    );
    final presets = _isApple
        ? CupertinoSlidingSegmentedControl<GlucoseReportPreset>(
            groupValue: _preset,
            onValueChanged: pick,
            children: {for (final p in GlucoseReportPreset.values) p: text(p)},
          )
        : SegmentedButton<GlucoseReportPreset>(
            segments: [
              for (final p in GlucoseReportPreset.values)
                ButtonSegment(value: p, label: text(p)),
            ],
            selected: {?_preset},
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            onSelectionChanged: (s) => pick(s.isEmpty ? null : s.first),
          );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [presets, custom],
    );
  }

  /// The saved report language if the app supports it, else the app's.
  Locale _reportLocale(BuildContext context) {
    final code = ref.watch(glucoseReportLanguageProvider);
    for (final l in AppLocalizations.supportedLocales) {
      if (l.languageCode == code) return l;
    }
    return Localizations.localeOf(context);
  }

  Future<void> _pickLanguage(Locale current) async {
    final options = AppLocalizations.supportedLocales;
    Widget label(Locale o) => Text(
      _languageName(o),
      key: Key('glucose-report-language-${o.languageCode}'),
    );
    final Locale? picked;
    if (_isApple) {
      picked = await showCupertinoModalPopup<Locale>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: Text(AppLocalizations.of(ctx).glucoseReportLanguage),
          actions: [
            for (final o in options)
              CupertinoActionSheetAction(
                isDefaultAction: o.languageCode == current.languageCode,
                onPressed: () => Navigator.of(ctx).pop(o),
                child: label(o),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
        ),
      );
    } else {
      picked = await showModalBottomSheet<Locale>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(AppLocalizations.of(ctx).glucoseReportLanguage),
              ),
              for (final o in options)
                ListTile(
                  title: label(o),
                  trailing: o.languageCode == current.languageCode
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.of(ctx).pop(o),
                ),
            ],
          ),
        ),
      );
    }
    if (picked == null || !mounted) return;
    await ref
        .read(settingsProvider.notifier)
        .setGlucoseReportLanguage(picked.languageCode);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reportLocale = _reportLocale(context);
    final now = ref.watch(glucoseClockProvider)();
    final window = _window(now);
    final async = ref.watch(glucoseReportProvider(window));
    final appBar = AppBar(
      title: Text(l.glucoseReportOpen),
      actions: [
        HmmIconButton(
          icon: adaptiveIcon(
            context,
            material: Icons.translate,
            apple: CupertinoIcons.globe,
          ),
          tooltip: l.glucoseReportLanguage,
          onPressed: () => _pickLanguage(reportLocale),
        ),
        const HelpButton(helpId: HelpId.glucoseReport),
      ],
    );
    if (async.hasError && isGlucoseCloudApiUnavailable(async.error!)) {
      return Scaffold(appBar: appBar, body: const GlucoseCloudApiMessage());
    }

    final Widget sheetBody;
    if (async.hasValue) {
      sheetBody = _Document(data: async.requireValue);
    } else if (async.hasError) {
      // Type only: the error text can quote stored data.
      debugPrint('Glucose report failed to load (${async.error.runtimeType})');
      sheetBody = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l.glucoseLoadFailed, textAlign: TextAlign.center),
        ),
      );
    } else {
      sheetBody = const Center(child: CircularProgressIndicator.adaptive());
    }

    return Scaffold(
      appBar: appBar,
      body: WideColumn(
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: _picker(l, now, window),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  // The document is drawn in the report language; the app
                  // chrome around it stays in the app's language.
                  child: Localizations.override(
                    context: context,
                    locale: reportLocale,
                    child: _Sheet(child: sheetBody),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White "paper" in light and dark mode alike: a light theme and a
/// transparent Material give everything inside dark text and light colours.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final outer = Theme.of(context);
    return DecoratedBox(
      key: const Key('glucose-report-sheet'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFD1D1D6)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Theme(
          data: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: outer.colorScheme.primary,
            ),
            platform: outer.platform,
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

const _ink = Colors.black87;
const _muted = Colors.black54;

/// The report's content: header, summary, chart, then one item per reading
/// (built lazily, so a year of readings stays smooth).
class _Document extends StatelessWidget {
  const _Document({required this.data});

  final GlucoseReportData data;

  @override
  Widget build(BuildContext context) {
    final r = data.report;
    final top = <Widget>[
      _Header(report: r),
      const Divider(height: 32),
      _Summary(report: r),
      if (!r.isEmpty) ...[
        const SizedBox(height: 16),
        SizedBox(
          key: const Key('glucose-report-chart'),
          height: 160,
          child: GlucoseTrendChart(data: data.chart, interactive: false),
        ),
        const Divider(height: 32),
        _TableHeader(report: r),
      ],
    ];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      itemCount: top.length + r.rows.length,
      itemBuilder: (context, i) => i < top.length
          ? top[i]
          : _RowLine(report: r, row: r.rows[i - top.length]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.report});

  final GlucoseReport report;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final r = report;
    final w = r.window;
    final muted = text.bodyMedium?.copyWith(color: _muted);
    final range = r.range;
    String inUnit(num v) =>
        _num(GlucoseValue(v, range!.unit).inUnit(r.unit), r.unit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.glucoseReportTitle,
          key: const Key('glucose-report-title'),
          style: text.titleLarge?.copyWith(
            color: _ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (r.patientNameFor(Localizations.localeOf(context).languageCode)
            case final name?) ...[
          const SizedBox(height: 6),
          Text(
            name,
            key: const Key('glucose-report-name'),
            style: text.titleMedium?.copyWith(color: _ink),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          l.glucoseReportPeriodRange(
            DateFormat.MMMd(locale).format(w.firstDay),
            DateFormat.yMMMd(locale).format(w.lastDay),
            w.days,
          ),
          key: const Key('glucose-report-period'),
          style: text.bodyLarge?.copyWith(color: _ink),
        ),
        const SizedBox(height: 4),
        Text(
          l.glucoseReportPrepared(
            DateFormat.yMMMd(locale).format(r.preparedAt),
          ),
          style: muted,
        ),
        Text(l.glucoseReportUnit(r.unit.wire), style: muted),
        Text(
          range == null
              ? l.glucoseReportNoTarget
              : l.glucoseReportTarget(
                  inUnit(range.low),
                  inUnit(range.high),
                  r.unit.wire,
                ),
          style: muted,
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.report});

  final GlucoseReport report;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final r = report;
    final s = r.stats;
    final heading = text.titleMedium?.copyWith(
      color: _ink,
      fontWeight: FontWeight.w600,
    );
    final label = text.bodySmall?.copyWith(color: _muted);
    final value = text.titleLarge?.copyWith(color: _ink);
    final body = text.bodyMedium?.copyWith(color: _ink);

    Widget stat(String name, String v) => ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 88),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name, style: label),
          Text(v, style: value),
        ],
      ),
    );

    return Column(
      key: const Key('glucose-report-summary'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.glucoseReportSummary, style: heading),
        const SizedBox(height: 8),
        if (r.isEmpty)
          Text(
            l.glucoseReportEmpty,
            key: const Key('glucose-report-empty'),
            style: body,
          )
        else ...[
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              stat(l.glucoseReportCount, '${s.count}'),
              stat(l.glucoseReportAverage, _num(s.average!, r.unit)),
              if (s.inRangePct != null)
                stat(l.glucoseReportInRange, '${s.inRangePct}%'),
              stat(l.glucoseReportLowest, _num(r.lowest!, r.unit)),
              stat(l.glucoseReportHighest, _num(r.highest!, r.unit)),
            ],
          ),
          if (r.range != null) ...[
            const SizedBox(height: 12),
            Text(
              l.glucoseReportBands(
                r.bandCounts[GlucoseBand.below] ?? 0,
                r.bandCounts[GlucoseBand.inRange] ?? 0,
                r.bandCounts[GlucoseBand.above] ?? 0,
              ),
              style: body,
            ),
          ],
          if (s.tagAverages.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(l.glucoseReportByTag, style: label),
            for (final e in s.tagAverages.entries)
              Text(
                l.glucoseReportTagLine(
                  glucoseContextLabel(e.key, l),
                  _num(e.value, r.unit),
                  r.tagCounts[e.key] ?? 0,
                ),
                style: body,
              ),
          ],
        ],
      ],
    );
  }
}

/// Column widths shared by the table header and the rows.
const _flex = [3, 3, 2, 3, 3];

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.report});

  final GlucoseReport report;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final style = text.labelMedium?.copyWith(
      color: _muted,
      fontWeight: FontWeight.w600,
    );
    final names = [
      l.glucoseReportDate,
      l.glucoseTableTime,
      report.unit.wire,
      l.glucoseTableTag,
      l.glucoseTableRange,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.glucoseReportReadings,
          style: text.titleMedium?.copyWith(
            color: _ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < names.length; i++)
              Expanded(
                flex: _flex[i],
                child: Text(names[i], style: style),
              ),
          ],
        ),
        const Divider(height: 12),
      ],
    );
  }
}

class _RowLine extends StatelessWidget {
  const _RowLine({required this.report, required this.row});

  final GlucoseReport report;
  final GlucoseReportRow row;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: _ink);
    final w = row.takenAt.wall;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: w.hour, minute: w.minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final cells = [
      row.firstOfDay
          ? DateFormat.MMMd(locale).format(row.takenAt.wallDate)
          : '',
      time,
      _num(row.glucose.inUnit(report.unit), report.unit),
      row.tag == null ? '—' : glucoseContextLabel(row.tag!, l),
      row.band == null ? '—' : glucoseBandLabel(row.band!, l),
    ];
    return Container(
      key: Key('glucose-report-row-${row.id}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: row.firstOfDay
          ? const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFE5E5EA))),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: _flex[i],
              // Time and reading never break mid-number: at large text
              // sizes they shrink to fit their column instead.
              child: i == 1 || i == 2
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        cells[i],
                        softWrap: false,
                        style: i == 2
                            ? style?.copyWith(fontWeight: FontWeight.w600)
                            : style,
                      ),
                    )
                  : Text(cells[i], style: style),
            ),
        ],
      ),
    );
  }
}
