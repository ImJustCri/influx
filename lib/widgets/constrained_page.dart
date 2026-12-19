import 'package:flutter/material.dart';
import '../theme.dart';

/// Wraps a secondary page's body in a centered max-width container so content
/// stays readable on large screens instead of stretching full-width.
class ConstrainedPage extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ConstrainedPage({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.secondaryPageMaxWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          child: child,
        ),
      ),
    );
  }
}
