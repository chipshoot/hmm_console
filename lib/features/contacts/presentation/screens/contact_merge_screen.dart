import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/repository_providers.dart';
import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../calendar/contract/i_calendar_repository.dart';
import '../../../calendar/states/calendar_providers.dart';
import '../../domain/contact_merge.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/contact_birthday.dart';
import '../../states/contact_merge_service.dart';
import '../../states/contacts_state.dart';
import '../contact_labels.dart';
import '../widgets/contact_photo.dart';

/// The two stored contacts to merge (both "me" flags as stored), or null
/// when either is gone.
final _pairProvider = FutureProvider.autoDispose
    .family<(Contact, Contact)?, (String, String)>((ref, ids) async {
      await ref.watch(contactsStateProvider.future);
      final raw = {
        for (final c
            in await ref.watch(contactRepositoryModeProvider).getContactsRaw())
          c.id: c,
      };
      final a = raw[ids.$1];
      final b = raw[ids.$2];
      return a == null || b == null ? null : (a, b);
    });

/// Two contacts side by side: pick the one to keep, a value for each field
/// they disagree on, and which phones, emails and addresses stay.
class ContactMergeScreen extends ConsumerStatefulWidget {
  const ContactMergeScreen({super.key, required this.a, required this.b});

  final String a;
  final String b;

  @override
  ConsumerState<ContactMergeScreen> createState() => _ContactMergeScreenState();
}

class _ContactMergeScreenState extends ConsumerState<ContactMergeScreen> {
  MergeDraft? _draft;
  bool _busy = false;

  String _fieldLabel(MergeField f, AppLocalizations l) => switch (f) {
    MergeField.contactType => l.contactMergeType,
    MergeField.firstName => l.contactFirstName,
    MergeField.lastName => l.contactLastName,
    MergeField.organizationName => l.contactOrganizationName,
    MergeField.englishName => l.contactEnglishName,
    MergeField.company => l.contactCompanyLabel,
    MergeField.jobTitle => l.contactJobTitleLabel,
    MergeField.department => l.contactDepartmentLabel,
    MergeField.website => l.contactWebsiteLabel,
    MergeField.birthday => l.contactBirthday,
    MergeField.relationship => l.contactRelationship,
    MergeField.notes => l.contactNotes,
    MergeField.photo => l.contactMergePhoto,
  };

  Widget _value(Contact c, MergeField f, AppLocalizations l) {
    final v = mergeFieldValue(c, f);
    if (f == MergeField.photo) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: ContactPhoto(contact: c, size: 40),
      );
    }
    final text = switch (v) {
      ContactBirthday b =>
        '${b.year != null ? '${b.year}-' : ''}${b.month}-${b.day}'
            '${b.calendar == BirthdayCalendar.lunar ? ' (${l.contactBirthdayLunar})' : ''}',
      ContactType t =>
        t == ContactType.organization
            ? l.contactTypeOrganization
            : l.contactTypePerson,
      ContactRelationship r =>
        (r.customLabel?.trim().isNotEmpty ?? false)
            ? r.customLabel!
            : relationshipLabel(r.category, l),
      _ => '$v',
    };
    return Text(text);
  }

  ICalendarRepository? _calendar() {
    try {
      return ref.read(calendarRepositoryProvider);
    } catch (_) {
      return null; // Cloud API mode: appointments stay as they are.
    }
  }

  void _done(String message) {
    final messenger = ScaffoldMessenger.of(context);
    ref.invalidate(contactsStateProvider);
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/contacts/duplicates');
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _merge(AppLocalizations l) async {
    final d = _draft!;
    setState(() => _busy = true);
    try {
      await mergeContacts(
        contacts: ref.read(contactRepositoryModeProvider),
        tags: ref.read(tagRepositoryProvider),
        calendar: _calendar(),
        merged: buildMerged(d),
        dropped: d.dropped,
      );
      if (mounted) _done(l.contactMergeDone);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.contactMergeFailed)));
    }
  }

  Future<void> _notSame(AppLocalizations l) async {
    final d = _draft!;
    setState(() => _busy = true);
    try {
      await markNotDuplicates(
        ref.read(contactRepositoryModeProvider),
        d.kept,
        d.dropped,
      );
      if (mounted) _done(l.contactMergeNotSameDone);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.contactsLoadFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(_pairProvider((widget.a, widget.b)));
    final pair = async.value;
    if (pair != null && _draft == null) {
      final kept = defaultKept(
        pair.$1,
        pair.$2,
        preferId: ref.read(selfContactProvider)?.id,
      );
      _draft = MergeDraft(
        kept: kept,
        dropped: identical(kept, pair.$1) ? pair.$2 : pair.$1,
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l.contactMergeTitle),
        actions: const [HelpButton(helpId: HelpId.contactMerge)],
      ),
      body: _draft == null
          ? Center(
              child: async.isLoading
                  ? const CircularProgressIndicator.adaptive()
                  : Text(l.contactNotFound),
            )
          : _body(l, _draft!),
    );
  }

  Widget _body(AppLocalizations l, MergeDraft d) {
    final theme = Theme.of(context);
    final both = d.kept.id == widget.a
        ? [d.kept, d.dropped]
        : [d.dropped, d.kept];
    final fields = conflicts(d.kept, d.dropped);
    final items = <(String, String)>[];
    final seen = <String>{};
    void add(MergeItemKind kind, String raw) {
      final key = mergeItemKey(kind, raw);
      if (seen.add(key)) items.add((key, raw));
    }

    for (final c in [d.kept, d.dropped]) {
      for (final p in c.phones) {
        add(MergeItemKind.phone, p.number);
      }
      for (final e in c.emails) {
        add(MergeItemKind.email, e.address);
      }
      for (final a in c.addresses) {
        add(MergeItemKind.address, a.value);
      }
    }
    final bothMe = d.kept.isSelf && d.dropped.isSelf;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l.contactMergeKeep, style: theme.textTheme.titleMedium),
        Text(l.contactMergeKeepHint, style: theme.textTheme.bodySmall),
        RadioGroup<String>(
          groupValue: d.kept.id,
          onChanged: (id) {
            if (id == null || id == d.kept.id) return;
            setState(() => _draft = d.swapped());
          },
          child: Column(
            children: [
              for (final c in both)
                RadioListTile<String>(
                  key: Key('contact-merge-keep-${c.id}'),
                  contentPadding: EdgeInsets.zero,
                  value: c.id,
                  secondary: ContactPhoto(contact: c, size: 36),
                  title: Text(c.displayName),
                ),
            ],
          ),
        ),
        if (fields.isNotEmpty) ...[
          const Divider(height: 32),
          Text(l.contactMergePick, style: theme.textTheme.titleMedium),
          for (final f in fields)
            RadioGroup<bool>(
              key: Key('contact-merge-field-${f.name}'),
              groupValue: d.useDropped.contains(f),
              onChanged: (useDropped) {
                if (useDropped == null) return;
                final next = {...d.useDropped};
                useDropped ? next.add(f) : next.remove(f);
                setState(() => _draft = d.copyWith(useDropped: next));
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _fieldLabel(f, l),
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  RadioListTile<bool>(
                    key: Key('contact-merge-field-${f.name}-kept'),
                    contentPadding: EdgeInsets.zero,
                    value: false,
                    title: _value(d.kept, f, l),
                  ),
                  RadioListTile<bool>(
                    key: Key('contact-merge-field-${f.name}-dropped'),
                    contentPadding: EdgeInsets.zero,
                    value: true,
                    title: _value(d.dropped, f, l),
                  ),
                ],
              ),
            ),
        ],
        if (items.isNotEmpty) ...[
          const Divider(height: 32),
          Text(l.contactMergeItems, style: theme.textTheme.titleMedium),
          for (final (key, raw) in items)
            CheckboxListTile(
              key: Key('contact-merge-item-$key'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: !d.unticked.contains(key),
              title: Text(raw),
              onChanged: (on) {
                final next = {...d.unticked};
                on == true ? next.remove(key) : next.add(key);
                setState(() => _draft = d.copyWith(unticked: next));
              },
            ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('contact-merge-do'),
          onPressed: _busy ? null : () => _merge(l),
          child: Text(l.contactMergeDo),
        ),
        if (!bothMe) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('contact-merge-not-same'),
            onPressed: _busy ? null : () => _notSame(l),
            child: Text(l.contactMergeNotSame),
          ),
        ],
      ],
    );
  }
}
