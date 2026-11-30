import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

Widget? _hint(BuildContext context, String key, bool show, String label) => show
    ? Text(
        label,
        key: Key(key),
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      )
    : null;

/// A text field on a card's edit screen, with the "Not read" hint a renewal
/// shows for a field the scan didn't read.
class IdCardTextField extends StatelessWidget {
  const IdCardTextField({
    super.key,
    required this.keyPrefix,
    required this.field,
    required this.label,
    required this.controller,
    this.notRead = false,
    required this.notReadLabel,
    this.keyboardType,
  });

  final String keyPrefix;
  final String field;
  final String label;
  final TextEditingController controller;
  final bool notRead;
  final String notReadLabel;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      key: Key('$keyPrefix-field-$field'),
      controller: controller,
      keyboardType: keyboardType ?? TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        helper: _hint(
          context,
          '$keyPrefix-not-read-$field',
          notRead,
          notReadLabel,
        ),
      ),
    ),
  );
}

/// A date on a card's edit screen: tap to pick; shows the "Not read" hint.
class IdCardDateField extends StatelessWidget {
  const IdCardDateField({
    super.key,
    required this.keyPrefix,
    required this.field,
    required this.label,
    required this.notSetLabel,
    this.value,
    this.notRead = false,
    required this.notReadLabel,
    required this.onChanged,
  });

  final String keyPrefix;
  final String field;
  final String label;
  final String notSetLabel;
  final DateTime? value;
  final bool notRead;
  final String notReadLabel;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final hint = _hint(
      context,
      '$keyPrefix-not-read-$field',
      notRead,
      notReadLabel,
    );
    return ListTile(
      key: Key('$keyPrefix-field-$field'),
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value == null ? notSetLabel : DateFormat.yMMMd().format(value!)),
          ?hint,
        ],
      ),
      trailing: const Icon(Icons.calendar_today_outlined),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(1950),
          lastDate: DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}
