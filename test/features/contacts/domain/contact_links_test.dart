import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/contacts/domain/contact_links.dart';

void main() {
  test('websiteUri adds https', () {
    expect(websiteUri('acme.com').toString(), 'https://acme.com');
    expect(
      websiteUri(' www.acme.com/team ').toString(),
      'https://www.acme.com/team',
    );
    expect(websiteUri('http://x.cn').toString(), 'http://x.cn');
    expect(
      websiteUri('HTTPS://A.com').toString().toLowerCase(),
      'https://a.com',
    );
    expect(websiteUri(''), isNull);
    expect(websiteUri(' '), isNull);
    expect(websiteUri(null), isNull);
  });
}
