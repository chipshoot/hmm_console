import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/cards/contact_code_scanner.dart';
import 'package:hmm_console/features/doc_scan/data/cards/qr_card_reader.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/business_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';
import 'package:hmm_console/features/doc_scan/domain/read_context.dart';
import 'package:hmm_console/features/doc_scan/domain/receipts/service/receipt_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/scan_input.dart';
import 'dart:typed_data';

class _Scanner implements ContactCodeScanner {
  _Scanner(this.result);
  final BusinessCardDraft? result;
  @override
  Future<BusinessCardDraft?> scan(ScanInput input) async => result;
}

ReadContext _ctx() => ReadContext.memoised(
  mode: ReceiptExtractorMode.onDevice,
  ocr: () async => null,
);

final _input = ScanInput(bytes: Uint8List(1), contentType: 'image/jpeg');

void main() {
  test('vCard text', () {
    final d = draftFromCodeText(
      'BEGIN:VCARD\r\nVERSION:3.0\r\nN:Lee;Bob;;;\r\nFN:Bob Lee\r\n'
      'ORG:Acme Inc.;R&D\r\nTITLE:CTO\r\nTEL;TYPE=CELL:+1 647 555 0100\r\n'
      'TEL;TYPE=WORK,VOICE:416 555 0199\r\nEMAIL;TYPE=INTERNET:bob@acme.com\r\n'
      'URL:https://acme.com\r\nADR;TYPE=WORK:;;123 King St W;Toronto;ON;M5H 1A1;Canada\r\n'
      'END:VCARD',
    )!;
    expect(d.source, DraftSource.machineReadable);
    expect(d.fullName, 'Bob Lee');
    expect((d.familyName, d.givenName), ('Lee', 'Bob'));
    expect(d.organization, 'Acme Inc.');
    expect(d.department, 'R&D');
    expect(d.jobTitle, 'CTO');
    expect(d.phones, const [
      CardPhone('+1 647 555 0100', CardPhoneKind.mobile),
      CardPhone('416 555 0199', CardPhoneKind.work),
    ]);
    expect(d.emails, ['bob@acme.com']);
    expect(d.website, 'https://acme.com');
    expect(d.address, '123 King St W, Toronto, ON, M5H 1A1, Canada');
  });

  test('MECARD text', () {
    final d = draftFromCodeText(
      'MECARD:N:Lee,Bob;TEL:4165550199;EMAIL:bob@acme.com;URL:acme.com;;',
    )!;
    expect(d.fullName, 'Bob Lee');
    expect((d.familyName, d.givenName), ('Lee', 'Bob'));
    expect(d.phones.single.number, '4165550199');
    expect(d.emails, ['bob@acme.com']);
    expect(d.website, 'acme.com');
  });

  test('escaped characters in a vCard', () {
    final d = draftFromCodeText(
      'BEGIN:VCARD\nFN:Lee\\, Bob\nNOTE:x\nEND:VCARD',
    )!;
    expect(d.fullName, 'Lee, Bob');
  });

  test('non-contact text', () {
    expect(draftFromCodeText('https://example.com'), isNull);
    expect(draftFromCodeText(''), isNull);
  });

  test('the reader passes the scanner result through', () async {
    const d = BusinessCardDraft(
      source: DraftSource.machineReadable,
      fullName: 'Bob',
    );
    expect(await QrCardReader(_Scanner(d)).read(_input, _ctx()), d);
    expect(await QrCardReader(_Scanner(null)).read(_input, _ctx()), isNull);
    expect(QrCardReader(_Scanner(null)).kind, ReaderKind.onDevice);
  });
}
