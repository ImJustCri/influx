import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/pages/expenses/add_expense_page.dart';
import 'package:influx/pages/switch/switch_page.dart';
import 'package:influx/widgets/bottom_nav/bottom_navbar.dart';
import 'package:influx/widgets/smooth_page_route.dart';
import '../../providers/profile_provider.dart';
import 'expenses/expenses_page.dart';
import 'groups/groups_page.dart';
import 'home_page.dart';
import '../widgets/global_background.dart';
import '../theme.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _currentIndex = 0;

  late final List<Widget> _pages;

  static const _navItems = [
    (LucideIcons.house, 'Home'),
    (LucideIcons.arrow_left_right, 'Switch'),
    (LucideIcons.banknote, 'Spese'),
    (LucideIcons.users, 'Gruppi'),
  ];

  @override
  void initState() {
    super.initState();
    _pages = [
      const HomePage(showAppBar: true),
      const SwitchPage(),
      const ExpensesPage(),
      const GroupsPage(),
    ];
  }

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
              final isDesktop = AppBreakpoints.isDesktop(constraints.maxWidth);

              if (isDesktop) {
                return _buildDesktopLayout(constraints.maxWidth);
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

  Widget _buildDesktopLayout(double screenWidth) {
    // On desktop, hide the home page app bar since the sidebar has logo + profile
    final desktopPages = [
      const HomePage(showAppBar: false),
      const SwitchPage(),
      const ExpensesPage(),
      const GroupsPage(),
    ];

    final maxContentWidth = AppBreakpoints.contentMaxWidthFor(screenWidth);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildFloatingSidebar(screenWidth),
                const SizedBox(width: 24),
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: desktopPages,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Floating sidebar card — fully rounded pill design.
  Widget _buildFloatingSidebar(double screenWidth) {
    final profileAsync = ref.watch(profileProvider);
    final sidebarWidth = AppBreakpoints.sidebarWidthFor(screenWidth);

    return Container(
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(48),
        border: Border.all(
          color: AppColors.containerBorder.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // App logo from assets
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Image.asset(
              'assets/logo/logo.png',
              height: 36,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 28),
          // Nav items — pill-shaped
          ...List.generate(_navItems.length, (index) {
            final (icon, label) = _navItems[index];
            final isSelected = _currentIndex == index;
            final contentColor = isSelected
                ? AppColors.white
                : const Color(0xFF6D678D);

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _onDestinationSelected(index),
                  borderRadius: BorderRadius.circular(28),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.purple.withValues(alpha: 0.3)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        Icon(icon, color: contentColor, size: 20),
                        const SizedBox(width: 14),
                        Text(
                          label,
                          style: TextStyle(
                            color: contentColor,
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
          const SizedBox(height: 16),
          // Add expense button — pill-shaped, prominent
          Material(
            color: AppColors.purple,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _onAddPressed,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(LucideIcons.plus, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Aggiungi spesa',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Spacer(),
          // Profile section — pill-shaped, clickable, real name + pfp
          profileAsync.maybeWhen(
            data: (profile) {
              final avatarUrl = profile?.avatarUrl;
              final fullName = profile?.fullName;

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.pushNamed(context, '/profile'),
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.containerBackground,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppColors.containerBorder.withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.purple,
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.backgroundAccent,
                            backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                                ? NetworkImage(avatarUrl)
                                : null,
                            child: avatarUrl == null || avatarUrl.isEmpty
                                ? const Icon(
                                    LucideIcons.circle_user,
                                    color: AppColors.white,
                                    size: 18,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            fullName ?? 'utente',
                            style: const TextStyle(
                              color: AppColors.whiteDim,
                              fontSize: 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(
                          LucideIcons.chevron_right,
                          color: AppColors.whiteDim,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
            orElse: () => Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.containerBackground,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Row(
                children: [
                  Icon(LucideIcons.circle_user, color: AppColors.white, size: 20),
                  SizedBox(width: 12),
                  Text('utente', style: TextStyle(color: AppColors.whiteDim)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
