import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../pages/preferences/interface_settings_page.dart';
import '../../theme.dart';

class MainBottomNav extends ConsumerWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onAddPressed;

  const MainBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onAddPressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showTextHints = ref.watch(navbarTextHintsProvider).value ?? true;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            // Main pill navbar
            Expanded(
              child: Container(
                height: 64,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.backgroundAccent,
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(
                    color: AppColors.containerBorder.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    _buildNavItem(0, LucideIcons.house, 'Home', showTextHints),
                    _buildNavItem(1, LucideIcons.arrow_left_right, 'Switch', showTextHints),
                    _buildNavItem(2, LucideIcons.banknote, 'Spese', showTextHints),
                    _buildNavItem(3, LucideIcons.users, 'Gruppi', showTextHints),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Plus button (separate circle)
            Material(
              color: AppColors.purple,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onAddPressed();
                },
                customBorder: const CircleBorder(),
                child: const SizedBox(
                  width: 56,
                  height: 56,
                  child: Icon(
                    LucideIcons.plus,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label,
    bool showTextHints,
  ) {
    final isSelected = selectedIndex == index;
    final contentColor = isSelected ? AppColors.white : const Color(0xFF6D678D);

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onDestinationSelected(index);
            },
            borderRadius: BorderRadius.circular(30),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              height: 60,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.purple.withValues(alpha: 0.25)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    color: contentColor,
                    size: showTextHints ? 20 : 22,
                  ),
                  if (showTextHints) ...[
                    const SizedBox(height: 3),
                    Text(
                      label,
                      style: TextStyle(
                        color: contentColor,
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
