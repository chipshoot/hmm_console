import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// From this available width (pt) screens switch to their wide layout.
/// Below it they build exactly their phone layout.
const double kWideBreakpoint = 720;

/// From this width the glucose list adds its summary panel.
const double kWidePanelBreakpoint = 1000;

bool isWideWidth(double width) => width >= kWideBreakpoint;

/// Centres [child] in a column at most [maxWidth] wide on wide screens.
/// Below [kWideBreakpoint] it returns [child] untouched, so phones keep
/// their layout exactly.
class WideColumn extends StatelessWidget {
  const WideColumn({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (!isWideWidth(c.maxWidth)) return child;
      return Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          key: const Key('wide-column'),
          width: math.min(maxWidth, c.maxWidth),
          child: child,
        ),
      );
    },
  );
}
