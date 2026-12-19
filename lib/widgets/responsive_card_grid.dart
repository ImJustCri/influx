import 'package:flutter/material.dart';

/// Responsive grid that switches between a single column (narrow screens)
/// and a multi-column grid (wide screens). Each child is wrapped as a card.
class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> children;
  final double minCardWidth;
  final double spacing;
  final double runSpacing;

  const ResponsiveCardGrid({
    super.key,
    required this.children,
    this.minCardWidth = 300,
    this.spacing = 16,
    this.runSpacing = 16,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = (constraints.maxWidth / minCardWidth).floor().clamp(1, 4);

        if (crossAxisCount <= 1) {
          // Single column: stack vertically
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) SizedBox(height: runSpacing),
              ],
            ],
          );
        }

        // Multi-column grid
        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: spacing,
          mainAxisSpacing: runSpacing,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: _computeAspectRatio(constraints.maxWidth, crossAxisCount),
          children: children,
        );
      },
    );
  }

  double _computeAspectRatio(double maxWidth, int crossAxisCount) {
    final cardWidth = (maxWidth - spacing * (crossAxisCount - 1)) / crossAxisCount;
    // Assume cards are roughly 140px tall
    return cardWidth / 140;
  }
}
