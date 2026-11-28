import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/doc_scan/domain/ocr_text.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/profile_matcher.dart';
import 'package:hmm_console/features/doc_scan/domain/profiles/scan_profile.dart';

import '../fixtures/fuel_ocr_fixtures.dart';

ScanProfile p(String id, List<String> kw) => ScanProfile(
  id: id,
  docType: 'fuelReceipt',
  name: id,
  matchKeywords: kw,
  fields: const {},
);

void main() {
  final m = ProfileMatcher();
  test('matches on any keyword', () {
    expect(
      m.match(costcoLike, [costcoLikeProfile, petroLikeProfile], {}),
      costcoLikeProfile,
    );
  });
  test('keywords are upper-cased before matching', () {
    expect(
      m.match(costcoLike, [
        p('a', ['costco wholesale']),
      ], {})?.id,
      'a',
    );
  });
  test('most keywords wins', () {
    final a = p('a', ['COSTCO']);
    final b = p('b', ['COSTCO', 'GAS STATION']);
    expect(m.match(costcoLike, [a, b], {})?.id, 'b');
  });
  test('duplicate keywords count once', () {
    final a = p('a', ['COSTCO', 'COSTCO']);
    final b = p('b', ['COSTCO', 'GAS STATION']);
    expect(m.match(costcoLike, [a, b], {})?.id, 'b');
  });
  test('tie goes to most recently used', () {
    final a = p('a', ['COSTCO']);
    final b = p('b', ['COSTCO']);
    final usage = {
      'a': ProfileUsage(lastUsed: DateTime(2026, 1, 1)),
      'b': ProfileUsage(lastUsed: DateTime(2026, 6, 1)),
    };
    expect(m.match(costcoLike, [a, b], usage)?.id, 'b');
  });
  test('null lastUsed is oldest; full tie goes to list order', () {
    final a = p('a', ['COSTCO']);
    final b = p('b', ['COSTCO']);
    expect(m.match(costcoLike, [a, b], {})?.id, 'a');
    expect(
      m
          .match(
            costcoLike,
            [a, b],
            {'b': ProfileUsage(lastUsed: DateTime(2026))},
          )
          ?.id,
      'b',
    );
  });
  test('no keyword -> null', () {
    expect(m.match(noHeader, [costcoLikeProfile], {}), isNull);
    expect(m.match(const OcrText([]), [costcoLikeProfile], {}), isNull);
  });
}
