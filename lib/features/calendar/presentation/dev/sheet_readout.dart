// Hidden test readout for appointment sheet scans: shows how the phone read
// a letter, masked, so its reader can be tuned for a new letter layout.
// Off by default; a long press on Scan sheet turns it on or off (per device).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../doc_scan/data/appointments/appointment_sheet_parser.dart';

const _prefKey = 'calendar.sheetReadout';

/// Whether the readout shows after each sheet scan on this device.
class SheetReadoutNotifier extends Notifier<bool> {
  var _touched = false;

  @override
  bool build() {
    SharedPreferences.getInstance().then((p) {
      // A toggle before the saved value arrived wins.
      if (!_touched) state = p.getBool(_prefKey) ?? false;
    });
    return false;
  }

  /// Flips it now and saves in the background; returns the new value.
  bool toggle() {
    _touched = true;
    final on = state = !state;
    SharedPreferences.getInstance().then((p) => p.setBool(_prefKey, on));
    return on;
  }
}

final sheetReadoutProvider = NotifierProvider<SheetReadoutNotifier, bool>(
  SheetReadoutNotifier.new,
);

const _keep = {
  'appointment',
  'appt',
  'date',
  'time',
  'location',
  'where',
  'clinic',
  'department',
  'dept',
  'service',
  'unit',
  'patient',
  'name',
  're',
  'to',
  'dear',
  'dr',
  'doctor',
  'mr',
  'mrs',
  'ms',
  'tel',
  'phone',
  'fax',
  'call',
  'address',
  'hospital',
  'health',
  'centre',
  'center',
  'medical',
  'please',
  'come',
  'report',
  'arrive',
  'floor',
  'room',
  'building',
  'suite',
  'level',
  'st',
  'rd',
  'ave',
  'blvd',
  'street',
  'road',
  'avenue',
  'drive',
  'dob',
  'birth',
  'am',
  'pm',
  'on',
  'at',
  'with',
  'minutes',
  'early',
  'by',
};

/// [l] with every letter shown as a/A and every digit as 9, except label
/// words that say what a line is.
String maskSheetLine(String l) => l.replaceAllMapped(RegExp(r'[A-Za-z]+|\d'), (
  m,
) {
  final w = m[0]!;
  if (RegExp(r'\d').hasMatch(w)) return '9';
  if (_keep.contains(w.toLowerCase())) return w;
  return w.replaceAll(RegExp('[A-Z]'), 'A').replaceAll(RegExp('[a-z]'), 'a');
});

/// One row per OCR line: [P] patient block, [A] used as the place, then the
/// masked line.
List<String> sheetReadoutRows(List<String> lines, {required String? address}) {
  final patient = appointmentSheetPatientLines(lines);
  return [
    for (var i = 0; i < lines.length; i++)
      '${patient.contains(i)
          ? '[P]'
          : address != null && address.contains(lines[i].trim()) && lines[i].trim().isNotEmpty
          ? '[A]'
          : '[ ]'} ${maskSheetLine(lines[i])}',
  ];
}

Future<void> showSheetReadout(
  BuildContext context,
  String? rawText, {
  required String? address,
}) {
  final rows = sheetReadoutRows((rawText ?? '').split('\n'), address: address);
  final text = rows.join('\n');
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Scan readout (test)'),
      content: SingleChildScrollView(
        child: SelectableText(
          text,
          style: const TextStyle(fontFamily: 'Menlo', fontSize: 11),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: text)),
          child: const Text('Copy'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
