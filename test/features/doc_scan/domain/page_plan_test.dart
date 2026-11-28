import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/attachments/picker/image_byte_source.dart';
import 'package:hmm_console/features/doc_scan/domain/ids/driver_licence_type.dart';
import 'package:hmm_console/features/doc_scan/domain/page_plan.dart';

PickedImageBytes page(int n) => PickedImageBytes(
  bytes: Uint8List.fromList([n]),
  originalName: 'page$n.jpg',
  contentType: 'image/jpeg',
);

void main() {
  final p1 = page(1);
  final p2 = page(2);

  test('licence plan: nothing scanned', () {
    final r = const DriverLicenceType().pagePlan.assign(const []);
    expect(r.at(0), isNull);
    expect(r.at(1), isNull);
    expect(r.ignoredCount, 0);
  });
  test('unbounded plan keeps every page', () {
    final r = const PagePlan(minPages: 1).assign([p1, p2, page(3)]);
    expect(r.pages.length, 3);
    expect(r.ignoredCount, 0);
  });
  test('fuel-shaped plan keeps one', () {
    final r = const PagePlan(minPages: 1, maxPages: 1).assign([p1, p2]);
    expect(r.ignoredCount, 1);
    expect(r.at(0), same(p1));
  });
}
