import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/picker/image_attachment_picker.dart';
import 'package:hmm_console/core/data/attachments/picker/image_byte_source.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/core/llm/contract/contract.dart';
import 'package:hmm_console/core/llm/llm_client.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/contacts/presentation/screens/contact_edit_screen.dart';
import 'package:hmm_console/features/contacts/states/pinyin_transcriber_provider.dart';
import 'package:hmm_console/features/doc_scan/data/cards/contact_code_scanner.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/business_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/business_card_type.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/document_type.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_outcome.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_pipeline.dart';
import 'package:hmm_console/features/doc_scan/providers/doc_scan_providers.dart';
import 'package:hmm_console/l10n/gen/app_localizations.dart';

import '../data/contact_repository_fakes.dart';
import '../fake_pinyin_transcriber.dart';

class _Pipeline implements ScanPipeline {
  _Pipeline(this.outcomes);
  final List<ScanOutcome<BusinessCardDraft>> outcomes;
  int runs = 0;
  @override
  Future<ScanOutcome<D>> run<D extends DocDraft>(
    DocumentType<D> type,
    ScanInput input,
  ) async => outcomes[runs++] as ScanOutcome<D>;
}

class _Picker implements ImageByteSource {
  @override
  Future<PickedImageBytes?> pick(AttachmentPickSource source) async =>
      PickedImageBytes(
        bytes: Uint8List.fromList([1, 2, 3]),
        originalName: 'card.jpg',
        contentType: 'image/jpeg',
      );
}

class _NoClient implements LlmClient {
  @override
  Future<LlmResponse> complete(
    LlmRequest r, {
    String? engineId,
    String? purpose,
    CancelToken? cancel,
  }) => throw UnimplementedError();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _NoScanner implements ContactCodeScanner {
  @override
  Future<BusinessCardDraft?> scan(ScanInput input) async => null;
}

const _bob = BusinessCardDraft(
  source: DraftSource.onDeviceParser,
  fullName: 'Bob Lee',
  organization: 'Acme Inc.',
  phones: [CardPhone('647 555 0100', CardPhoneKind.mobile)],
  emails: ['bob@acme.com'],
);

ScanOutcome<BusinessCardDraft> _checked(BusinessCardDraft d) =>
    ScanChecked(draft: d, via: ReaderKind.onDevice);

Future<InMemoryContactRepository> _mount(
  WidgetTester t,
  _Pipeline pipeline,
) async {
  t.view.physicalSize = const Size(390, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = InMemoryContactRepository();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        contactRepositoryModeProvider.overrideWithValue(repo),
        pinyinTranscriberProvider.overrideWithValue(FakePinyinTranscriber()),
        cardScanPipelineProvider.overrideWithValue(pipeline),
        businessCardTypeProvider.overrideWithValue(
          BusinessCardType(_NoClient(), _NoScanner()),
        ),
        imageByteSourceProvider.overrideWithValue(_Picker()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Navigator(
          pages: const [
            MaterialPage(child: Scaffold(body: Text('previous'))),
            MaterialPage(child: ContactEditScreen()),
          ],
          onDidRemovePage: (_) {},
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

Future<void> _scan(WidgetTester t, {required bool back}) async {
  await t.tap(find.byKey(const Key('contact-scan-card')));
  await t.pumpAndSettle();
  await t.tap(find.text('Take a photo'));
  // The scan spinner animates while the "Scan the back?" dialog is up.
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
  await t.tap(find.text(back ? 'Scan' : 'Skip'));
  await t.pumpAndSettle();
}

Future<Contact> _save(WidgetTester t, InMemoryContactRepository repo) async {
  await t.tap(find.byKey(const Key('contact-save')));
  await t.pumpAndSettle();
  return (await repo.getContacts()).single;
}

void main() {
  testWidgets('scan fills a new contact as a person', (t) async {
    final repo = await _mount(t, _Pipeline([_checked(_bob)]));
    await _scan(t, back: false);
    expect(find.text('Filled 4 fields from the card'), findsOneWidget);
    expect(find.text('Bob'), findsWidgets);
    expect(find.text('Acme Inc.'), findsWidgets);
    final c = await _save(t, repo);
    expect(c.contactType, ContactType.person);
    expect((c.firstName, c.lastName, c.company), ('Bob', 'Lee', 'Acme Inc.'));
    expect(c.phones.single.number, '647 555 0100');
    expect(c.emails.single.address, 'bob@acme.com');
  });

  testWidgets('scan never overwrites typed text', (t) async {
    final repo = await _mount(t, _Pipeline([_checked(_bob)]));
    await t.enterText(find.byKey(const Key('contact-first-name')), 'Robert');
    await t.pump();
    await _scan(t, back: false);
    final c = await _save(t, repo);
    expect(c.firstName, 'Robert');
    expect(c.company, 'Acme Inc.');
  });

  testWidgets('the back side is merged in', (t) async {
    final repo = await _mount(
      t,
      _Pipeline([
        _checked(_bob),
        _checked(
          const BusinessCardDraft(
            source: DraftSource.onDeviceParser,
            emails: ['bob@acme.com', 'sales@acme.com'],
            website: 'acme.com',
          ),
        ),
      ]),
    );
    await _scan(t, back: true);
    final c = await _save(t, repo);
    expect(c.emails.map((e) => e.address), ['bob@acme.com', 'sales@acme.com']);
    expect(c.website, 'acme.com');
  });

  testWidgets('an empty scan says so', (t) async {
    await _mount(t, _Pipeline([const ScanEmpty()]));
    await t.tap(find.byKey(const Key('contact-scan-card')));
    await t.pumpAndSettle();
    await t.tap(find.text('Take a photo'));
    await t.pumpAndSettle();
    expect(find.text('Nothing readable on this card'), findsOneWidget);
  });
}
