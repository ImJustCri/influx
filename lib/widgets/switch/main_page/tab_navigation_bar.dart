import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import '../../../theme.dart';
import '../../../widgets/app_container.dart';
import 'tab_button.dart';

class TabNavigationBar extends StatelessWidget {
  final int selectedTabIndex;
  final ValueChanged<int> onTabTapped;

  const TabNavigationBar({
    super.key,
    required this.selectedTabIndex,
    required this.onTabTapped,
  });

  static const Color _ecoColor = Color(0xFF4CAF50);

  @override
  Widget build(BuildContext context) {
    final bool isFirst = selectedTabIndex == 0;
    final Color indicatorColor = isFirst ? AppColors.containerBackground : _ecoColor;

    return AppContainer(
      padding: const EdgeInsets.all(4),
      child: Stack(
        children: [
          // Sliding pill behind the buttons
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              alignment: isFirst ? Alignment.centerLeft : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: indicatorColor,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: indicatorColor.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          Row(
            children: [
              Expanded(
                child: TabButton(
                  label: 'Risparmio',
                  icon: LucideIcons.piggy_bank,
                  isSelected: selectedTabIndex == 0,
                  onTap: () => onTabTapped(0),
                ),
              ),
              Expanded(
                child: TabButton(
                  label: 'ecoSwitch',
                  icon: LucideIcons.leaf,
                  isSelected: selectedTabIndex == 1,
                  onTap: () => onTabTapped(1),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}