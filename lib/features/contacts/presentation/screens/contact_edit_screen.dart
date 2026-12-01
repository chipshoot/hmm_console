import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/attachments/picker/image_attachment_picker.dart';
import '../../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../doc_scan/domain/cards/business_card_draft.dart';
import '../../../doc_scan/domain/cards/card_checks.dart';
import '../../../doc_scan/domain/scan_input.dart';
import '../../../doc_scan/domain/scan_outcome.dart';
import '../../../doc_scan/presentation/run_scan_with_consent.dart';
import '../../../doc_scan/presentation/scan_source_sheet.dart';
import '../../../doc_scan/providers/doc_scan_providers.dart';
import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/contact_name.dart';
import '../../domain/entities/contact.dart';
import '../../domain/pinyin_transcriber.dart';
import '../../states/contact_edit_state.dart';
import '../../states/device_region_provider.dart';
import '../../states/pinyin_transcriber_provider.dart';
import '../birthday_text.dart';
import '../contact_labels.dart';
import '../widgets/birthday_picker.dart';
import '../widgets/address_editor.dart';
import '../widgets/contact_photo.dart';
import '../../../notes/presentation/widgets/note_tag_field.dart';
import '../../../../core/data/repository_providers.dart'
    show contactRepositoryModeProvider, tagRepositoryProvider;
import '../../states/contact_tags_state.dart';
import '../../../../core/data/local/local_tag_repository.dart'
    show NoteTagLabel;
import '../widgets/labeled_field_editor.dart';
import 'contact_detail_screen.dart' show contactByIdProvider;

/// Create ([contactId] null) or edit one contact. After a successful save it
/// pops: to the list when creating, to the detail screen when editing.
class ContactEditScreen extends ConsumerStatefulWidget {
  const ContactEditScreen({super.key, this.contactId, this.selfCard = false});

  final String? contactId;

  /// A new contact starts with "This is me" on (Settings -> Profile).
  final bool selfCard;

  @override
  ConsumerState<ContactEditScreen> createState() => _ContactEditScreenState();
}

class _ContactEditScreenState extends ConsumerState<ContactEditScreen> {
  /// The contact as first loaded. Pinned so the edit session (its provider
  /// key, in-flight guard and controllers) stays stable even if the stored
  /// contact changes mid-edit or right after a save, before the pop.
  Contact? _pinned;

  @override
  Widget build(BuildContext context) {
    final id = widget.contactId;
    if (id == null) {
      return _ContactForm(
        initial: Contact(
          id: '',
          contactType: ContactType.person,
          isSelf: widget.selfCard,
        ),
        isCreate: true,
      );
    }
    final l = AppLocalizations.of(context);
    final async = ref.watch(contactByIdProvider(id));
    final contact = _pinned ??= async.value;
    if (contact != null) return _ContactForm(initial: contact, isCreate: false);
    return Scaffold(
      appBar: AppBar(actions: const [HelpButton(helpId: HelpId.contactEdit)]),
      body: Center(
        child: async.isLoading
            ? const CircularProgressIndicator()
            : async.hasError
            ? Text(l.contactsLoadFailed)
            : Text(l.contactNotFound, key: const Key('contact-not-found')),
      ),
    );
  }
}

class _ContactForm extends ConsumerStatefulWidget {
  const _ContactForm({required this.initial, required this.isCreate});

  final Contact initial;
  final bool isCreate;

  @override
  ConsumerState<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends ConsumerState<_ContactForm> {
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _org;
  late final TextEditingController _custom;
  late final TextEditingController _notes;
  late final TextEditingController _phoneticFamily;
  late final TextEditingController _phoneticGiven;
  late final TextEditingController _english;
  late final TextEditingController _company;
  late final TextEditingController _jobTitle;
  late final TextEditingController _department;
  late final TextEditingController _website;

  /// The English name field stays once shown, so clearing it mid-edit on a
  /// Latin-only contact doesn't make it vanish.
  late bool _englishShown;
  var _addresses = GlobalKey<AddressEditorState>();

  /// What the phone, email and address editors start from: the opened
  /// contact, then the result of each card scan (they are re-seeded then).
  late Contact _seed = widget.initial;

  /// The tags as edited; null until the user changes them, so an untouched
  /// form never writes tags.
  List<String>? _tags;
  int _scanGen = 0;
  bool _scanning = false;

  /// "More name options": open for Chinese names or any option set; opens by
  /// itself when Chinese is typed, until the user toggles it.
  bool _nameOptionsOpen = false;
  bool _nameOptionsToggled = false;

  /// Automatic pinyin shown as grey hint text in empty phonetic fields.
  String _hintFamily = '';
  String _hintGiven = '';
  Timer? _hintDebounce;

  @override
  void initState() {
    super.initState();
    final c = widget.initial;
    _first = TextEditingController(text: c.firstName ?? '');
    _last = TextEditingController(text: c.lastName ?? '');
    _org = TextEditingController(text: c.organizationName ?? '');
    _custom = TextEditingController(text: c.relationship.customLabel ?? '');
    _notes = TextEditingController(text: c.notes ?? '');
    _phoneticFamily = TextEditingController(text: c.phoneticFamily ?? '');
    _phoneticGiven = TextEditingController(text: c.phoneticGiven ?? '');
    _english = TextEditingController(text: c.englishName ?? '');
    _company = TextEditingController(text: c.company ?? '');
    _jobTitle = TextEditingController(text: c.jobTitle ?? '');
    _department = TextEditingController(text: c.department ?? '');
    _website = TextEditingController(text: c.website ?? '');
    _englishShown = (c.englishName ?? '').isNotEmpty;
    _nameOptionsOpen =
        ContactName.hasChinese(c.firstName) ||
        ContactName.hasChinese(c.lastName) ||
        c.nameOrder != ContactNameOrder.auto ||
        (c.phoneticFamily ?? '').isNotEmpty ||
        (c.phoneticGiven ?? '').isNotEmpty;
    _recomputeHints();
  }

  @override
  void dispose() {
    _hintDebounce?.cancel();
    _first.dispose();
    _last.dispose();
    _org.dispose();
    _custom.dispose();
    _notes.dispose();
    _phoneticFamily.dispose();
    _phoneticGiven.dispose();
    _english.dispose();
    _company.dispose();
    _jobTitle.dispose();
    _department.dispose();
    _website.dispose();
    super.dispose();
  }

  PinyinTranscriber? _transcriber() {
    try {
      return ref.read(pinyinTranscriberProvider);
    } catch (e) {
      debugPrint('ContactEdit: pinyin unavailable (${e.runtimeType})');
      return null;
    }
  }

  /// Hints come from the same transcriber the list sorts with. A failure
  /// leaves the hint empty; type only in the log.
  void _recomputeHints() {
    final t = _transcriber();
    String hint(String part, {required bool family}) {
      if (t == null || !ContactName.hasChinese(part)) return '';
      try {
        return (family ? t.family(part) : t.given(part)).join(' ');
      } catch (e) {
        debugPrint('ContactEdit: pinyin hint failed (${e.runtimeType})');
        return '';
      }
    }

    _hintFamily = hint(_last.text, family: true);
    _hintGiven = hint(_first.text, family: false);
  }

  void _onNameChanged() {
    if (!_nameOptionsToggled &&
        !_nameOptionsOpen &&
        (ContactName.hasChinese(_first.text) ||
            ContactName.hasChinese(_last.text))) {
      setState(() => _nameOptionsOpen = true);
    }
    _hintDebounce?.cancel();
    _hintDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(_recomputeHints);
    });
  }

  /// Choose / Take / Remove photo: a Cupertino action sheet on iOS, a bottom
  /// sheet elsewhere. Picker errors become a snackbar; the form stays open.
  Future<void> _photoMenu() async {
    final l = AppLocalizations.of(context);
    final notifier = ref.read(
      contactEditStateProvider(widget.initial).notifier,
    );
    final messenger = ScaffoldMessenger.of(context);
    final canRemove = notifier.hasPhoto;
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final options = <(_PhotoAction, String)>[
      (_PhotoAction.choose, l.contactPhotoChoose),
      (_PhotoAction.take, l.contactPhotoTake),
      if (canRemove) (_PhotoAction.remove, l.contactPhotoRemove),
    ];
    final _PhotoAction? action;
    if (isIos) {
      action = await showCupertinoModalPopup<_PhotoAction>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          actions: [
            for (final (a, label) in options)
              CupertinoActionSheetAction(
                isDestructiveAction: a == _PhotoAction.remove,
                onPressed: () => Navigator.of(ctx).pop(a),
                child: Text(label),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l.commonCancel),
          ),
        ),
      );
    } else {
      action = await showModalBottomSheet<_PhotoAction>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Wrap(
            children: [
              for (final (a, label) in options)
                ListTile(
                  leading: Icon(switch (a) {
                    _PhotoAction.choose => Icons.photo_library_outlined,
                    _PhotoAction.take => Icons.photo_camera_outlined,
                    _PhotoAction.remove => Icons.delete_outline,
                  }),
                  title: Text(label),
                  onTap: () => Navigator.of(ctx).pop(a),
                ),
              ListTile(
                title: Text(l.commonCancel),
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      );
    }
    if (action == null) return;
    if (action == _PhotoAction.remove) {
      notifier.removePhoto();
      return;
    }
    try {
      await notifier.pickPhoto(
        action == _PhotoAction.take
            ? AttachmentPickSource.camera
            : AttachmentPickSource.gallery,
      );
    } on AttachmentPickerException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      debugPrint('ContactEdit: photo pick failed (${e.runtimeType})');
      messenger.showSnackBar(SnackBar(content: Text(l.contactPhotoPickFailed)));
    }
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    // Captured before the await: nothing below touches context or ref after it.
    final notifier = ref.read(
      contactEditStateProvider(widget.initial).notifier,
    );
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Checked before any await, so the reveal and snackbar use live state.
    if (notifier.phoneticInvalid) {
      setState(() => _nameOptionsOpen = true);
      messenger.showSnackBar(
        SnackBar(content: Text(l.contactPhoneticFixToSave)),
      );
      return;
    }
    if (notifier.addressesInvalid) {
      messenger.showSnackBar(
        SnackBar(content: Text(l.contactAddressFixPostal)),
      );
      _addresses.currentState?.revealInvalidPostal();
      return;
    }
    final tags = _tags;
    // Read only when the tags changed: an untouched form never needs the
    // tag store (and must save even where it can't open).
    final contactsRepo = tags == null
        ? null
        : ref.read(contactRepositoryModeProvider);
    final tagRepo = tags == null ? null : ref.read(tagRepositoryProvider);
    try {
      final saved = await notifier.save();
      if (saved && tags != null && notifier.savedId != null) {
        try {
          await saveContactTags(
            contacts: contactsRepo!,
            tags: tagRepo!,
            contactId: notifier.savedId!,
            names: tags,
          );
        } catch (e) {
          debugPrint('ContactEdit: tags not saved (${e.runtimeType})');
          messenger.showSnackBar(
            SnackBar(content: Text(l.contactTagsSaveFailed)),
          );
        }
      }
      if (saved && navigator.mounted) navigator.pop();
    } catch (e) {
      // Type only: SqliteException's text appends the bound parameters,
      // i.e. the whole contact JSON.
      debugPrint('ContactEdit: save failed (${e.runtimeType})');
      messenger.showSnackBar(SnackBar(content: Text(l.contactSaveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = contactEditStateProvider(widget.initial);
    final data = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final c = data.contact;
    final tagsAsync = ref.watch(contactTagsProvider);
    // The saved tags, or null while unknown. A new contact has none to lose.
    final List<String>? loadedTags = widget.isCreate
        ? const []
        : switch (tagsAsync) {
            AsyncData(:final value) => [
              for (final t
                  in value[widget.initial.id] ?? const <NoteTagLabel>[])
                t.name,
            ],
            _ => null,
          };
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final nameError = data.nameError ? l.contactNameRequired : null;
    final isOrg = c.contactType == ContactType.organization;
    final theme = Theme.of(context);
    final chinese =
        ContactName.hasChinese(c.firstName) ||
        ContactName.hasChinese(c.lastName);
    // Keyed slots: the two fields swap places as Chinese is typed, and the
    // keys move the elements (focus, cursor) with them.
    final givenSlot = KeyedSubtree(
      key: const ValueKey('contact-given-slot'),
      child: _pad(
        TextField(
          key: const Key('contact-first-name'),
          controller: _first,
          decoration: InputDecoration(
            labelText: l.contactFirstName,
            errorText: nameError,
          ),
          onChanged: (v) {
            notifier.setFirstName(v);
            _onNameChanged();
          },
        ),
      ),
    );
    final familySlot = KeyedSubtree(
      key: const ValueKey('contact-family-slot'),
      child: _pad(
        TextField(
          key: const Key('contact-last-name'),
          controller: _last,
          decoration: InputDecoration(labelText: l.contactLastName),
          onChanged: (v) {
            notifier.setLastName(v);
            _onNameChanged();
          },
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isCreate ? l.contactAdd : l.contactEdit),
        actions: [
          if (!widget.isCreate)
            HmmIconButton(
              key: const Key('contact-scan-card'),
              icon: Icons.document_scanner_outlined,
              tooltip: l.contactScanCard,
              onPressed: _scanning ? null : _scanCard,
            ),
          HmmIconButton(
            key: const Key('contact-save'),
            icon: Icons.check,
            tooltip: l.commonSave,
            onPressed: _save,
          ),
          const HelpButton(helpId: HelpId.contactEdit),
        ],
      ),
      body: SafeArea(
        // Not a ListView: a lazy list disposes sections scrolled past its
        // cache extent, and the field editors would then rebuild from the
        // initial contact, reverting (and later overwriting) typed edits.
        // The form is bounded, so building it all at once is cheap.
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: Semantics(
                    button: true,
                    label: l.contactPhotoChange,
                    child: InkWell(
                      key: const Key('contact-photo-button'),
                      customBorder: const CircleBorder(),
                      onTap: _photoMenu,
                      child: ContactPhoto(
                        contact: c,
                        size: 120,
                        pending: data.pendingPhoto,
                        removed: data.photoRemoved,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.isCreate)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: OutlinedButton.icon(
                    key: const Key('contact-scan-card'),
                    icon: _scanning
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.document_scanner_outlined),
                    label: Text(l.contactScanCard),
                    onPressed: _scanning ? null : _scanCard,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: _TypeToggle(
                  isIos: isIos,
                  value: c.contactType,
                  onChanged: notifier.setType,
                ),
              ),
              if (isOrg)
                _pad(
                  TextField(
                    key: const Key('contact-org-name'),
                    controller: _org,
                    decoration: InputDecoration(
                      labelText: l.contactOrganizationName,
                      errorText: nameError,
                    ),
                    onChanged: notifier.setOrganizationName,
                  ),
                )
              else ...[
                // Same stored data either way; Chinese names read 姓 then 名.
                ...(chinese
                    ? [familySlot, givenSlot]
                    : [givenSlot, familySlot]),
                if (c.displayName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                    child: Text(
                      l.contactShownAs(c.displayName),
                      key: const Key('contact-name-preview'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ListTile(
                  key: const Key('contact-name-options'),
                  leading: const Icon(Icons.translate),
                  title: Text(l.contactNameOptions),
                  trailing: Icon(
                    _nameOptionsOpen ? Icons.expand_less : Icons.expand_more,
                  ),
                  onTap: () => setState(() {
                    _nameOptionsToggled = true;
                    _nameOptionsOpen = !_nameOptionsOpen;
                  }),
                ),
                if (_nameOptionsOpen) ...[
                  _pad(
                    Text(
                      l.contactNameOrder,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: _NameOrderToggle(
                      isIos: isIos,
                      value: c.nameOrder,
                      onChanged: notifier.setNameOrder,
                    ),
                  ),
                  _pad(
                    TextField(
                      key: const Key('contact-phonetic-family'),
                      controller: _phoneticFamily,
                      decoration: InputDecoration(
                        labelText: l.contactPhoneticFamily,
                        hintText: _hintFamily.isEmpty ? null : _hintFamily,
                        floatingLabelBehavior: _hintFamily.isEmpty
                            ? null
                            : FloatingLabelBehavior.always,
                        errorText:
                            ContactName.isValidPhonetic(c.phoneticFamily ?? '')
                            ? null
                            : l.contactPhoneticInvalid,
                      ),
                      onChanged: notifier.setPhoneticFamily,
                    ),
                  ),
                  _pad(
                    TextField(
                      key: const Key('contact-phonetic-given'),
                      controller: _phoneticGiven,
                      decoration: InputDecoration(
                        labelText: l.contactPhoneticGiven,
                        hintText: _hintGiven.isEmpty ? null : _hintGiven,
                        floatingLabelBehavior: _hintGiven.isEmpty
                            ? null
                            : FloatingLabelBehavior.always,
                        errorText:
                            ContactName.isValidPhonetic(c.phoneticGiven ?? '')
                            ? null
                            : l.contactPhoneticInvalid,
                      ),
                      onChanged: notifier.setPhoneticGiven,
                    ),
                  ),
                ],
              ],
              // Offered for a name written in Chinese (or one that already
              // has an English name): a Latin name needs no second one.
              if (_englishShown || ContactName.hasChinese(c.displayName))
                _pad(
                  TextField(
                    key: const Key('contact-english-name'),
                    controller: _english,
                    decoration: InputDecoration(
                      icon: const Icon(Icons.language),
                      labelText: l.contactEnglishName,
                      helperText: l.contactEnglishNameHint,
                    ),
                    onChanged: (v) {
                      _englishShown = true;
                      notifier.setEnglishName(v);
                    },
                  ),
                ),
              if (!isOrg) ...[
                _pad(
                  TextField(
                    key: const Key('contact-edit-company'),
                    controller: _company,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      icon: const Icon(Icons.business_outlined),
                      labelText: l.contactCompanyLabel,
                    ),
                    onChanged: notifier.setCompany,
                  ),
                ),
                _pad(
                  TextField(
                    key: const Key('contact-edit-job-title'),
                    controller: _jobTitle,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      icon: const Icon(Icons.badge_outlined),
                      labelText: l.contactJobTitleLabel,
                    ),
                    onChanged: notifier.setJobTitle,
                  ),
                ),
                _pad(
                  TextField(
                    key: const Key('contact-edit-department'),
                    controller: _department,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      icon: const Icon(Icons.groups_outlined),
                      labelText: l.contactDepartmentLabel,
                    ),
                    onChanged: notifier.setDepartment,
                  ),
                ),
              ],
              _pad(
                TextField(
                  key: const Key('contact-edit-website'),
                  controller: _website,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    icon: const Icon(Icons.public),
                    labelText: l.contactWebsiteLabel,
                  ),
                  onChanged: notifier.setWebsite,
                ),
              ),
              LabeledFieldEditor(
                key: ValueKey('phones-editor-$_scanGen'),
                keyPrefix: 'phones',
                title: l.contactPhones,
                valueLabel: l.contactFieldPhone,
                addLabel: l.contactAddPhone,
                labels: phoneFieldLabels,
                // iOS's phone pad has no `+`; the signed number pad does.
                keyboardType: isIos
                    ? const TextInputType.numberWithOptions(signed: true)
                    : TextInputType.phone,
                countryCode: true,
                defaultRegion: ref.watch(deviceRegionProvider),
                initial: [
                  for (final p in _seed.phones)
                    LabeledFieldEntry(
                      label: p.label,
                      value: p.number,
                      extraFields: p.extraFields,
                      rawKnownValues: p.rawKnownValues,
                    ),
                ],
                onChanged: notifier.setPhones,
              ),
              LabeledFieldEditor(
                key: ValueKey('emails-editor-$_scanGen'),
                keyPrefix: 'emails',
                title: l.contactEmails,
                valueLabel: l.contactFieldEmail,
                addLabel: l.contactAddEmail,
                labels: emailFieldLabels,
                keyboardType: TextInputType.emailAddress,
                initial: [
                  for (final e in _seed.emails)
                    LabeledFieldEntry(
                      label: e.label,
                      value: e.address,
                      extraFields: e.extraFields,
                      rawKnownValues: e.rawKnownValues,
                    ),
                ],
                onChanged: notifier.setEmails,
              ),
              AddressEditor(
                key: _addresses,
                defaultRegion: ref.watch(deviceRegionProvider),
                initial: _seed.addresses,
                onChanged: notifier.setAddresses,
              ),
              _pad(
                DropdownButtonFormField<RelationshipCategory>(
                  key: const Key('contact-relationship'),
                  // Driven from state: DropdownButtonFormField re-syncs when
                  // initialValue changes, so "This is me" (which files the
                  // contact under `self`) shows here at once.
                  initialValue: c.relationship.category,
                  decoration: InputDecoration(labelText: l.contactRelationship),
                  items: [
                    for (final r in relationshipPickerOrder)
                      DropdownMenuItem(
                        value: r,
                        child: Text(relationshipLabel(r, l)),
                      ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    notifier.setRelationship(v);
                    if (v != RelationshipCategory.other) _custom.clear();
                  },
                ),
              ),
              if (c.relationship.category == RelationshipCategory.other)
                _pad(
                  TextField(
                    key: const Key('contact-custom-label'),
                    controller: _custom,
                    decoration: InputDecoration(
                      labelText: l.contactCustomRelationship,
                    ),
                    onChanged: notifier.setCustomLabel,
                  ),
                ),
              ListTile(
                key: const Key('contact-birthday'),
                leading: const Icon(Icons.cake),
                title: Text(l.contactBirthday),
                subtitle: Text(
                  c.birthday == null
                      ? l.contactBirthdayNotSet
                      : birthdayText(
                          c.birthday!,
                          Localizations.localeOf(context).toString(),
                        ),
                ),
                onTap: () async {
                  final r = await showBirthdayPicker(
                    context,
                    initial: c.birthday,
                  );
                  switch (r) {
                    case BirthdayPicked(:final birthday):
                      notifier.setBirthday(birthday);
                    case BirthdayCleared():
                      notifier.setBirthday(null);
                    case null:
                      break;
                  }
                },
              ),
              SwitchListTile.adaptive(
                key: const Key('contact-is-self'),
                title: Text(l.contactIsSelf),
                subtitle: Text(l.contactIsSelfHint),
                value: c.isSelf,
                onChanged: (v) {
                  notifier.setIsSelf(v);
                  // setIsSelf(true) nulls the custom label; the field must not
                  // bring the stale text back if Other is picked again.
                  if (v) _custom.clear();
                },
              ),
              _pad(
                TextField(
                  key: const Key('contact-notes'),
                  controller: _notes,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(labelText: l.contactNotes),
                  onChanged: notifier.setNotes,
                ),
              ),
              _pad(
                Column(
                  key: const Key('contact-tags'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.contactTagsTitle,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    NoteTagField(
                      names: _tags ?? loadedTags ?? const [],
                      // Locked until the saved tags are known: an edit made
                      // before then would replace tags the field never showed.
                      enabled: _tags != null || loadedTags != null,
                      onChanged: (v) => setState(() => _tags = v),
                    ),
                    if (tagsAsync.hasError && _tags == null)
                      Text(
                        l.contactTagsLoadFailed,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Reads one side of a card; null when the user stopped (no photo, no
  /// consent) or nothing was read. Messages are shown here.
  Future<BusinessCardDraft?> _readSide(AttachmentPickSource source) async {
    final picked = await ref.read(imageByteSourceProvider).pick(source);
    if (picked == null || !mounted) return null;
    final pipeline = ref.read(cardScanPipelineProvider);
    final type = ref.read(businessCardTypeProvider);
    final attempt = await runScanWithConsent<BusinessCardDraft>(
      context,
      ref,
      () => pipeline.run(
        type,
        ScanInput(
          bytes: picked.bytes,
          contentType: picked.contentType ?? 'image/jpeg',
        ),
      ),
      purpose: 'cards',
    );
    if (attempt == null || !mounted) return null;
    switch (attempt) {
      case ScanAttemptMessage<BusinessCardDraft>(:final message):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
        return null;
      case ScanAttemptOutcome<BusinessCardDraft>(:final outcome):
        return switch (outcome) {
          ScanChecked<BusinessCardDraft>(:final draft) => draft,
          ScanUnchecked<BusinessCardDraft>(:final bestPartial) => bestPartial,
          ScanEmpty<BusinessCardDraft>() => null,
        };
    }
  }

  Future<bool> _askBack() async {
    final l = AppLocalizations.of(context);
    final isIos =
        Theme.of(context).platform == TargetPlatform.iOS ||
        Theme.of(context).platform == TargetPlatform.macOS;
    final answer = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final title = Text(l.contactScanBackTitle);
        final body = Text(l.contactScanBackBody);
        if (isIos) {
          return CupertinoAlertDialog(
            title: title,
            content: body,
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.contactScanBackSkip),
              ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.contactScanBackScan),
              ),
            ],
          );
        }
        return AlertDialog(
          title: title,
          content: body,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.contactScanBackSkip),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.contactScanBackScan),
            ),
          ],
        );
      },
    );
    return answer ?? false;
  }

  /// Scan business card: front, then the back if wanted; fills empty fields.
  Future<void> _scanCard() async {
    final l = AppLocalizations.of(context);
    final source = await showScanSourceSheet(context, pdfEnabled: false);
    if (source == null || !mounted) return;
    final pick = source == ScanSource.camera
        ? AttachmentPickSource.camera
        : AttachmentPickSource.gallery;
    setState(() => _scanning = true);
    try {
      var draft = await _readSide(pick);
      if (!mounted) return;
      if (draft != null && await _askBack() && mounted) {
        final back = await _readSide(pick);
        if (back != null) draft = mergeCards(draft, back);
      }
      if (!mounted) return;
      final notifier = ref.read(
        contactEditStateProvider(widget.initial).notifier,
      );
      final filled = draft == null
          ? const <String>{}
          : notifier.applyScan(draft).filled;
      if (filled.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.contactScanNothing)));
        return;
      }
      final c = ref.read(contactEditStateProvider(widget.initial)).contact;
      void sync(TextEditingController ctl, String? v) {
        if (ctl.text != (v ?? '')) ctl.text = v ?? '';
      }

      setState(() {
        sync(_first, c.firstName);
        sync(_last, c.lastName);
        sync(_org, c.organizationName);
        sync(_english, c.englishName);
        if ((c.englishName ?? '').isNotEmpty) _englishShown = true;
        sync(_company, c.company);
        sync(_jobTitle, c.jobTitle);
        sync(_department, c.department);
        sync(_website, c.website);
        if (filled.any((f) => {'phones', 'emails', 'address'}.contains(f))) {
          _seed = c;
          _scanGen++;
          _addresses = GlobalKey<AddressEditorState>();
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.contactScanFilled(filled.length))),
      );
    } catch (e) {
      debugPrint('card scan failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.contactScanNothing)));
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Widget _pad(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: child,
  );
}

/// Person / organization toggle: Cupertino sliding control on iOS, Material
/// segmented button elsewhere.
enum _PhotoAction { choose, take, remove }

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({
    required this.isIos,
    required this.value,
    required this.onChanged,
  });

  final bool isIos;
  final ContactType value;
  final ValueChanged<ContactType> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (isIos) {
      return CupertinoSlidingSegmentedControl<ContactType>(
        key: const Key('contact-type'),
        groupValue: value,
        children: {
          for (final t in ContactType.values)
            t: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(contactTypeLabel(t, l)),
            ),
        },
        onValueChanged: (t) {
          if (t != null) onChanged(t);
        },
      );
    }
    return SegmentedButton<ContactType>(
      key: const Key('contact-type'),
      segments: [
        for (final t in ContactType.values)
          ButtonSegment(value: t, label: Text(contactTypeLabel(t, l))),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

/// Auto / Given name first / Family name first: Cupertino sliding control on
/// iOS, Material segmented button elsewhere (same pattern as [_TypeToggle]).
class _NameOrderToggle extends StatelessWidget {
  const _NameOrderToggle({
    required this.isIos,
    required this.value,
    required this.onChanged,
  });

  final bool isIos;
  final ContactNameOrder value;
  final ValueChanged<ContactNameOrder> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (isIos) {
      return CupertinoSlidingSegmentedControl<ContactNameOrder>(
        key: const Key('contact-name-order'),
        groupValue: value,
        children: {
          for (final o in ContactNameOrder.values)
            o: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(nameOrderLabel(o, l), textAlign: TextAlign.center),
            ),
        },
        onValueChanged: (o) {
          if (o != null) onChanged(o);
        },
      );
    }
    return SegmentedButton<ContactNameOrder>(
      key: const Key('contact-name-order'),
      showSelectedIcon: false,
      segments: [
        for (final o in ContactNameOrder.values)
          ButtonSegment(value: o, label: Text(nameOrderLabel(o, l))),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}
