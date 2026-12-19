import 'package:flutter/material.dart';
import '../theme.dart';
import 'constrained_page.dart';

class PagePadding extends StatelessWidget {
  final Widget child;
  final bool constrainWidth;

  const PagePadding({
    super.key,
    required this.child,
    this.constrainWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final horizontal = AppBreakpoints.pageHorizontalPadding(width);

    final padded = Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: 24),
      child: child,
    );

    if (constrainWidth) {
      return ConstrainedPage(child: padded);
    }
    return padded;
  }
}