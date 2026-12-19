import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:influx/pages/expenses/add_expense_page.dart';
import 'package:influx/pages/switch/switch_page.dart';
import 'package:influx/widgets/bottom_nav/bottom_navbar.dart';
import 'package:influx/widgets/smooth_page_route.dart';
import 'expenses/expenses_page.dart';
import 'groups/groups_page.dart';
import 'home_page.dart';
import '../widgets/global_background.dart';
import '../theme.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomePage(),
    const SwitchPage(),
    const ExpensesPage(),
    const GroupsPage(),
  ];

  static const _navItems = [
    (LucideIcons.house, 'Home'),
    (LucideIcons.arrow_left_right, 'Switch'),
    (LucideIcons.banknote, 'Spese'),
    (LucideIcons.users, 'Gruppi'),
  ];

  void _onDestinationSelected(int index) {
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
  }

  void _onAddPressed() {
    HapticFeedback.selectionClick();
    Navigator.of(context).pushSmooth(AddExpensePage());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0D1230),
            Color(0xFF190B28),
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(
              child: GlobalBackground(),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 900;

              if (isDesktop) {
                return _buildDesktopLayout();
              }
              return _buildMobileLayout();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      extendBody: true,
      bottomNavigationBar: MainBottomNav(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onDestinationSelected,
        onAddPressed: _onAddPressed,
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Row(
        children: [
          _buildSideNavPill(),
          const SizedBox(width: 16),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: IndexedStack(
                  index: _currentIndex,
                  children: _pages,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onAddPressed,
        backgroundColor: AppColors.purple,
        child: const Icon(LucideIcons.plus, color: Colors.white, size: 28),
      ),
    );
  }

  /// Vertical pill navbar matching the bottom nav design system.
  Widget _buildSideNavPill() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          // Main pill container
          Container(
            width: 88,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.backgroundAccent,
              borderRadius: BorderRadius.circular(44),
              border: Border.all(
                color: AppColors.containerBorder.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Column(
              children: List.generate(_navItems.length, (index) {
                final (icon, label) = _navItems[index];
                final isSelected = _currentIndex == index;
                final contentColor = isSelected
                    ? AppColors.white
                    : const Color(0xFF6D678D);

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _onDestinationSelected(index),
                      borderRadius: BorderRadius.circular(38),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        height: 64,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.purple.withValues(alpha: 0.25)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(38),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, color: contentColor, size: 20),
                            const SizedBox(height: 3),
                            Text(
                              label,
                              style: TextStyle(
                                color: contentColor,
                                fontSize: 9,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
