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
          // Side navigation rail
          _buildSideNavRail(),
          const VerticalDivider(
            color: AppColors.containerBorder,
            width: 1,
            thickness: 1,
          ),
          // Main content with max width constraint
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: IndexedStack(
                  index: _currentIndex,
                  children: _pages,
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onAddPressed,
        backgroundColor: AppColors.purple,
        icon: const Icon(LucideIcons.plus, color: Colors.white),
        label: const Text('Aggiungi', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildSideNavRail() {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          // App logo/title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Text(
              'INFLUX',
              style: AppTypography.pageTitle.copyWith(
                fontSize: 28,
                letterSpacing: 4,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Nav items
          ...List.generate(_navItems.length, (index) {
            final (icon, label) = _navItems[index];
            final isSelected = _currentIndex == index;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _onDestinationSelected(index),
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.purple.withValues(alpha: 0.25)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          color: isSelected
                              ? AppColors.white
                              : const Color(0xFF6D678D),
                          size: 22,
                        ),
                        const SizedBox(width: 16),
                        Text(
                          label,
                          style: TextStyle(
                            color: isSelected
                                ? AppColors.white
                                : const Color(0xFF6D678D),
                            fontSize: 15,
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
        ],
      ),
    );
  }
}
