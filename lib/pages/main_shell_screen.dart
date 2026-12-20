import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/pages/expenses/add_expense_page.dart';
import 'package:influx/pages/switch/switch_page.dart';
import 'package:influx/widgets/bottom_nav/bottom_navbar.dart';
import 'package:influx/widgets/smooth_page_route.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/group.dart';
import '../../providers/groups/group_member_count_provider.dart';
import '../../providers/groups/groups_provider.dart';
import '../../providers/profile_provider.dart';
import 'expenses/expenses_page.dart';
import 'groups/group_detail_page.dart';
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
  bool _isGroupsExpanded = false;
  String? _selectedGroupId;

  late final List<Widget> _pages;

  static const _navItems = [
    (LucideIcons.house, 'Home'),
    (LucideIcons.arrow_left_right, 'Switch'),
    (LucideIcons.banknote, 'Spese'),
    (LucideIcons.users, 'Gruppi'),
  ];

  static const _groupsNavIndex = 3;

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
    setState(() {
      if (index == _groupsNavIndex) {
        _isGroupsExpanded = !_isGroupsExpanded;
        if (!_isGroupsExpanded) {
          _selectedGroupId = null;
        }
      } else {
        _selectedGroupId = null;
        _isGroupsExpanded = false;
      }
      _currentIndex = index;
    });
  }

  void _onGroupSelected(String groupId) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedGroupId = groupId;
      _currentIndex = _groupsNavIndex;
      _isGroupsExpanded = true;
    });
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
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Wave background image pinned to the top of the screen.
          // The bottom fades out via ShaderMask so it blends seamlessly
          // into the global background behind the page content.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.45,
            child: ShaderMask(
              shaderCallback: (rect) {
                return const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black,
                    Colors.black,
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.55, 1.0],
                ).createShader(rect);
              },
              blendMode: BlendMode.dstIn,
              child: Image.asset(
                'assets/others/wave_background.png',
                fit: BoxFit.fill,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ),
          IndexedStack(
            index: _currentIndex,
            children: _pages,
          ),
        ],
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
                  child: _selectedGroupId != null
                      ? _buildEmbeddedGroupDetail(_selectedGroupId!)
                      : IndexedStack(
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

  /// Renders a group's detail page directly in the main content area,
  /// without pushing it as a secondary route.
  Widget _buildEmbeddedGroupDetail(String groupId) {
    final groupsAsync = ref.watch(groupsProvider);
    final userId = Supabase.instance.client.auth.currentUser?.id;

    if (userId == null) {
      return const Center(
        child: Text('Non autenticato', style: AppTypography.containerBody),
      );
    }

    return groupsAsync.when(
      data: (groups) {
        Group? group;
        for (final g in groups) {
          if (g.id == groupId) {
            group = g;
            break;
          }
        }

        if (group == null) {
          return const Center(
            child: Text('Gruppo non trovato', style: AppTypography.containerBody),
          );
        }

        final selectedGroup = group;

        return Consumer(
          builder: (context, ref, child) {
            final countAsync = ref.watch(groupMemberCountProvider(selectedGroup.id));
            final memberCount = countAsync.maybeWhen(
              data: (count) => count,
              orElse: () => 0,
            );

            return GroupDetailPage(
              key: ValueKey('embedded_group_${selectedGroup.id}'),
              group: selectedGroup,
              isUserGroupOwner: selectedGroup.creatorId == userId,
              currentUserId: userId,
              memberCount: memberCount,
              embedded: true,
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Text('Errore: $error', style: AppTypography.containerBody),
      ),
    );
  }

  /// Expandable list of active groups shown below the "Gruppi" nav pill.
  /// Each group is tappable to open its detail page in the main content area.
  Widget _buildGroupsSublist() {
    final groupsAsync = ref.watch(groupsProvider);

    return groupsAsync.when(
      data: (groups) {
        final activeGroups =
            groups.where((g) => g.status == 'active').toList();

        if (activeGroups.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(left: 32, top: 4, bottom: 4),
            child: Text(
              'Nessun gruppo attivo',
              style: TextStyle(
                color: Color(0xFF6D678D),
                fontSize: 13,
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: activeGroups.map((group) {
            final isGroupSelected = _selectedGroupId == group.id;
            final color = isGroupSelected
                ? AppColors.white
                : const Color(0xFF6D678D);

            return Padding(
              padding: const EdgeInsets.only(left: 20, right: 4, top: 2, bottom: 2),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _onGroupSelected(group.id),
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isGroupSelected
                          ? AppColors.purple.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.users,
                          size: 15,
                          color: color,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            group.name,
                            style: TextStyle(
                              color: color,
                              fontSize: 13,
                              fontWeight: isGroupSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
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
          Expanded(
            child: SingleChildScrollView(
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
            final isGroups = index == _groupsNavIndex;
            final contentColor = isSelected
                ? AppColors.white
                : const Color(0xFF6D678D);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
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
                            if (isGroups) ...[
                              const Spacer(),
                              AnimatedRotation(
                                duration: const Duration(milliseconds: 200),
                                turns: _isGroupsExpanded ? 0.5 : 0.0,
                                child: Icon(
                                  LucideIcons.chevron_down,
                                  color: contentColor,
                                  size: 16,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (isGroups && _isGroupsExpanded) _buildGroupsSublist(),
              ],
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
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
