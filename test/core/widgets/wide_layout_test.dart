import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/widgets/wide_layout.dart';

Future<void> _pump(WidgetTester t, double width, [double height = 800]) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    const Directionality(
      textDirection: TextDirection.ltr,
      child: WideColumn(child: SizedBox.expand(key: Key('content'))),
    ),
  );
}

void main() {
  test('breakpoints', () {
    expect(kWideBreakpoint, 720);
    expect(kWidePanelBreakpoint, 1000);
    expect(isWideWidth(719), isFalse);
    expect(isWideWidth(720), isTrue);
  });

  testWidgets('719 wide: child as is, full width', (t) async {
    await _pump(t, 719);
    expect(find.byKey(const Key('wide-column')), findsNothing);
    expect(t.getSize(find.byKey(const Key('content'))).width, 719);
  });

  testWidgets('720 wide: a 720 column', (t) async {
    await _pump(t, 720);
    expect(t.getSize(find.byKey(const Key('wide-column'))).width, 720);
  });

  testWidgets('1194 wide: 720 column centred', (t) async {
    await _pump(t, 1194);
    final box = find.byKey(const Key('wide-column'));
    expect(t.getSize(box).width, 720);
    expect(t.getTopLeft(box).dx, (1194 - 720) / 2);
    expect(t.getSize(find.byKey(const Key('content'))).width, 720);
  });

  testWidgets('iPhone landscape (852x393): child as is', (t) async {
    await _pump(t, 852, 393);
    expect(find.byKey(const Key('wide-column')), findsNothing);
  });
}
