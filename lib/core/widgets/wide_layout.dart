import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// From this available width (pt) screens switch to their wide layout.
/// Below it they build exactly their phone layout.
const double kWideBreakpoint = 720;

/// From this width the glucose list adds its summary panel.
const double kWidePanelBreakpoint = 1000;

bool isWideWidth(double width) => width >= kWideBreakpoint;

/// A tablet-sized screen: its shortest side is at least this (pt). Keeps
/// iPhones on their phone layout even in landscape (same rule as video).
const double kTabletShortestSide = 600;

/// Whether to build the wide layout for [width] of available space: wide
/// enough, and on a tablet-sized screen, so an iPhone never changes.
bool isWideLayout(BuildContext context, double width) =>
    isWideWidth(width) &&
    MediaQuery.sizeOf(context).shortestSide >= kTabletShortestSide;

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
      if (!isWideLayout(context, c.maxWidth)) return child;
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
