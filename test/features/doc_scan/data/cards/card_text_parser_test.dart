import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/data/cards/card_text_parser.dart';
import 'package:hmm_console/features/doc_scan/domain/cards/business_card_draft.dart';
import 'package:hmm_console/features/doc_scan/domain/doc_ai_policy.dart';

void main() {
  test('English person card', () {
    final d = parseCardText([
      'Bob Lee',
      'Senior Engineer',
      'Acme Inc.',
      'M: 647-555-0100',
      'T: 416.555.0199',
      'F: 416 555 0198',
      'bob@acme.com',
      'www.acme.com',
      '123 King St W, Toronto, ON M5H 1A1',
    ])!;
    expect(d.source, DraftSource.onDeviceParser);
    expect(d.fullName, 'Bob Lee');
    expect(d.jobTitle, 'Senior Engineer');
    expect(d.organization, 'Acme Inc.');
    expect(d.phones, const [
      CardPhone('647-555-0100', CardPhoneKind.mobile),
      CardPhone('416.555.0199', CardPhoneKind.work),
      CardPhone('416 555 0198', CardPhoneKind.fax),
    ]);
    expect(d.emails, ['bob@acme.com']);
    expect(d.website, 'www.acme.com');
    expect(d.address, '123 King St W, Toronto, ON M5H 1A1');
  });

  test('Chinese person card', () {
    final d = parseCardText([
      '王小明',
      '销售经理',
      '市场部',
      '北京某某科技有限公司',
      '手机：138 0013 8000',
      '电话：010-6253 1234',
      '邮箱：wang@example.cn',
      '地址：北京市海淀区中关村大街1号',
    ])!;
    expect(d.fullName, '王小明');
    expect(d.jobTitle, '销售经理');
    expect(d.department, '市场部');
    expect(d.organization, '北京某某科技有限公司');
    expect(d.phones, const [
      CardPhone('138 0013 8000', CardPhoneKind.mobile),
      CardPhone('010-6253 1234', CardPhoneKind.work),
    ]);
    expect(d.emails, ['wang@example.cn']);
    expect(d.address, '北京市海淀区中关村大街1号');
  });

  test('two-language name on one line', () {
    final d = parseCardText(['王小明 Ming Wang', 'ming@example.cn'])!;
    expect(d.fullName, '王小明');
    expect(d.englishName, 'Ming Wang');
  });

  test('Chinese name and a separate Latin name line', () {
    final d = parseCardText(['王小明', 'Ming Wang', '13800138000'])!;
    expect(d.fullName, '王小明');
    expect(d.englishName, 'Ming Wang');
    expect(d.phones.single.number, '13800138000');
  });

  test('organization-only card', () {
    final d = parseCardText([
      'Acme Plumbing Ltd.',
      'Tel 416 555 0000',
      'info@acmeplumbing.ca',
    ])!;
    expect(d.fullName, isNull);
    expect(d.organization, 'Acme Plumbing Ltd.');
    expect(d.phones.single.kind, CardPhoneKind.work);
  });

  test('two numbers on one line', () {
    final d = parseCardText(['Bob Lee', 'T 416 555 0199  F 416 555 0198'])!;
    expect(d.phones.map((p) => p.kind), [
      CardPhoneKind.work,
      CardPhoneKind.fax,
    ]);
  });

  test('nothing readable', () {
    expect(parseCardText(['', '***']), isNull);
    expect(parseCardText(const []), isNull);
  });

  test('a Latin name above the Chinese name', () {
    final d = parseCardText(['Ming Ouyang', '欧阳明', 'ming@example.cn'])!;
    expect(d.fullName, '欧阳明');
    expect(d.englishName, 'Ming Ouyang');
  });

  test('two names split by a slash or bar', () {
    for (final line in [
      '欧阳明 / Ming Ouyang',
      '欧阳明|Ming Ouyang',
      'Ming Ouyang / 欧阳明',
    ]) {
      final d = parseCardText([line, 'ming@example.cn'])!;
      expect(d.fullName, '欧阳明', reason: line);
      expect(d.englishName, 'Ming Ouyang', reason: line);
    }
  });

  test('a phone and an email on one line', () {
    final d = parseCardText(['王小明', 'Tel: 010-12345678  Email: wang@x.cn'])!;
    expect(d.emails, ['wang@x.cn']);
    expect(d.phones, const [CardPhone('010-12345678', CardPhoneKind.work)]);
  });

  test('a phone and a website on one line', () {
    final d = parseCardText(['Bob Lee', 'T 416 555 0199   www.acme.com'])!;
    expect(d.phones.single.number, '416 555 0199');
    expect(d.website, 'www.acme.com');
  });
}
