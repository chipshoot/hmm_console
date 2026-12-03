import 'package:flutter/material.dart';

import 'wide_layout.dart';

@Deprecated(
  'Use AppScaffold (lib/core/widgets/app_scaffold.dart) for new/migrated '
  'screens. Kept for un-migrated screens only.',
)
class CommonScreenScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final bool automaticallyImplyLeading;
  final bool centerTitle;
  final bool withPadding;
  final List<Widget>? actions;
  final Widget? leading;
  final Widget? bottomNavigationBar;

  /// On wide screens, centre the body in a column this wide (null: full
  /// width). Phones are unaffected.
  final double? maxContentWidth;

  const CommonScreenScaffold({
    super.key,
    required this.title,
    required this.child,
    this.automaticallyImplyLeading = true,
    this.centerTitle = false,
    this.withPadding = true,
    this.bottomNavigationBar,
    this.actions,
    this.leading,
    this.maxContentWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: automaticallyImplyLeading,
        centerTitle: centerTitle,
        actions: actions,
        leading: leading,
      ),
      body: _wide(
        withPadding
            ? Padding(padding: const EdgeInsets.all(16.0), child: child)
            : child,
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }

  Widget _wide(Widget body) => maxContentWidth == null
      ? body
      : WideColumn(maxWidth: maxContentWidth!, child: body);
}
