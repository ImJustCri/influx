import 'package:flutter/material.dart';
import '../theme.dart';

class PagePadding extends StatelessWidget {
  final Widget child;

  const PagePadding({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final horizontal = AppBreakpoints.pageHorizontalPadding(width);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: 24),
      child: child,
    );
  }
}