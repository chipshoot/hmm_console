import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/adaptive_icon.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/glucose_range.dart';
import '../../domain/glucose_reading.dart';
import '../../domain/glucose_units.dart';
import 'glucose_row.dart';

// Column weights shared by the header and the rows, so columns line up.
// Weights (not fixed widths) keep large text from overflowing.
const _time = 2;
const _reading = 3;
const _tag = 3;
const _range = 3;
const double _source = 32;
const double _gap = 12;
const double _stripWidth = 4;

/// Column titles above the wide glucose table.
class GlucoseTableHeader extends StatelessWidget {
  const GlucoseTableHeader({super.key = const Key('glucose-table-header')});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    Widget cell(int flex, String text) => Expanded(
      flex: flex,
      child: Text(text.toUpperCase(), style: style),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        16 + _stripWidth,
        12,
        16,
        8,
      ),
      child: Row(
        spacing: _gap,
        children: [
          cell(_time, l.glucoseTableTime),
          cell(_reading, l.glucoseTableReading),
          cell(_tag, l.glucoseTableTag),
          cell(_range, l.glucoseTableRange),
          const SizedBox(width: _source),
        ],
      ),
    );
  }
}

/// One reading as a row of aligned columns, for wide screens: time,
/// reading, tag, band and source. Same actions as [GlucoseRow]: tap opens,
/// long press opens the menu, swiping left asks to delete.
class GlucoseTableRow extends StatelessWidget {
  const GlucoseTableRow({
    super.key,
    required this.reading,
    required this.unit,
    required this.range,
    required this.onTap,
    required this.onMenu,
    required this.onDelete,
  });

  final GlucoseReading reading;
  final GlucoseUnit unit;
  final GlucoseRange? range;
  final VoidCallback onTap;
  final VoidCallback onMenu;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = reading;
    final w = r.takenAt.wall;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: w.hour, minute: w.minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final band = bandFor(r.glucose, range);
    final fromHealth = r.source == GlucoseSource.appleHealth;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final tag = r.context;

    final row = Row(
      spacing: _gap,
      children: [
        Expanded(
          flex: _time,
          child: Text(time, style: muted),
        ),
        Expanded(
          flex: _reading,
          child: Text(
            r.glucose.display(unit),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: r.draft ? theme.disabledColor : null,
            ),
          ),
        ),
        Expanded(
          flex: _tag,
          child: tag == null
              ? Text('—', style: muted)
              : Text(
                  glucoseContextLabel(tag, l),
                  style: TextStyle(
                    color: glucoseTagColor(tag),
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
        Expanded(
          flex: _range,
          child: KeyedSubtree(
            key: Key('glucose-table-range-${r.id}'),
            child: band == null
                ? Text('—', style: muted)
                : Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 10,
                        color: glucoseBandColor(band, theme.colorScheme),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(glucoseBandLabel(band, l), style: muted),
                      ),
                    ],
                  ),
          ),
        ),
        SizedBox(
          width: _source,
          child: Icon(
            fromHealth
                ? adaptiveIcon(
                    context,
                    material: Icons.favorite_border,
                    apple: CupertinoIcons.heart,
                  )
                : adaptiveIcon(
                    context,
                    material: Icons.edit_outlined,
                    apple: CupertinoIcons.pencil,
                  ),
            size: 16,
            semanticLabel: fromHealth ? l.glucoseFromHealth : l.glucoseTyped,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );

    final cell = InkWell(
      onTap: onTap,
      onLongPress: onMenu,
      child: DecoratedBox(
        key: tag == null ? null : Key('glucose-tag-strip-${r.id}'),
        decoration: BoxDecoration(
          border: BorderDirectional(
            // Untagged rows keep a clear strip so the columns line up.
            start: BorderSide(
              color: tag == null ? Colors.transparent : glucoseTagColor(tag),
              width: _stripWidth,
            ),
            bottom: BorderSide(color: theme.dividerColor.withValues(alpha: .3)),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: row,
          ),
        ),
      ),
    );

    return Dismissible(
      key: ValueKey('glucose-table-row-${r.id}'),
      direction: DismissDirection.endToStart,
      background: const SizedBox.shrink(),
      secondaryBackground: Container(
        color: theme.colorScheme.errorContainer,
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Icon(
          Icons.delete_outline,
          semanticLabel: l.commonDelete,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      // The delete runs and the list rebuilds from the repository's change
      // stream, so Undo can bring the row back.
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: Material(type: MaterialType.transparency, child: cell),
    );
  }
}
