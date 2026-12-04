import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../contacts/domain/entities/contact.dart';

/// Picks a case's doctor from [doctors] (the Health hub's people). Returns
/// the picked contact id, `''` for None, or null when cancelled.
Future<String?> showHealthDoctorPicker(
  BuildContext context,
  List<Contact> doctors, {
  String? current,
}) {
  final l = AppLocalizations.of(context);
  final platform = Theme.of(context).platform;
  final apple =
      platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  Widget name(Contact c) =>
      Text(c.displayName, key: Key('health-doctor-${c.id}'));
  final none = Text(
    l.healthCaseDoctorNone,
    key: const Key('health-doctor-none'),
  );
  if (apple) {
    return showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l.healthCaseDoctorPick),
        message: doctors.isEmpty ? Text(l.healthCaseDoctorEmpty) : null,
        actions: [
          for (final c in doctors)
            CupertinoActionSheetAction(
              isDefaultAction: c.id == current,
              onPressed: () => Navigator.of(ctx).pop(c.id),
              child: name(c),
            ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: none,
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
        ),
      ),
    );
  }
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(l.healthCaseDoctorPick)),
            if (doctors.isEmpty)
              ListTile(subtitle: Text(l.healthCaseDoctorEmpty)),
            for (final c in doctors)
              ListTile(
                title: name(c),
                trailing: c.id == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(ctx).pop(c.id),
              ),
            ListTile(title: none, onTap: () => Navigator.of(ctx).pop('')),
          ],
        ),
      ),
    ),
  );
}
