import 'package:flutter/material.dart';
import '../theme.dart';

/// Wraps an [AppBar] so its leading/actions/title stay within the same
/// max-width constraint as the page body content on large screens.
///
/// The AppBar background remains full-width (it is transparent in this app);
/// only the interactive content is horizontally inset to align with the
/// constrained body below.
class ConstrainedAppBar extends StatelessWidget implements PreferredSizeWidget {
  final AppBar appBar;
  final double maxWidth;

  const ConstrainedAppBar({
    super.key,
    required this.appBar,
    this.maxWidth = AppBreakpoints.secondaryPageMaxWidth,
  });

  @override
  Size get preferredSize => appBar.preferredSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final inset =
            screenWidth > maxWidth ? (screenWidth - maxWidth) / 2 : 0.0;

        if (inset <= 0) return appBar;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: appBar,
        );
      },
    );
  }
}
