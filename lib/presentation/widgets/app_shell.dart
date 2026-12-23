import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'brand_mark.dart';
import 'liquid_glass.dart';

/// Adaptive Apple iOS Liquid Glass navigation shell:
/// - Phones (<900px): detached floating optical Liquid Glass capsule tab bar
///   hovering smoothly over content (`extendBody: true`).
/// - Tablets/desktop (>=900px): translucent frosted sidebar with quick New Chat
///   pill, aligned nav items, and private on-device badge.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<({String label, IconData icon, IconData selectedIcon})>
  destinations = [
    (
      label: 'New Chat',
      icon: Icons.edit_square,
      selectedIcon: Icons.edit_square,
    ),
    (
      label: 'History',
      icon: Icons.forum_outlined,
      selectedIcon: Icons.forum_rounded,
    ),
    (
      label: 'Models',
      icon: Icons.layers_outlined,
      selectedIcon: Icons.layers_rounded,
    ),
    (
      label: 'Discover',
      icon: Icons.auto_awesome_outlined,
      selectedIcon: Icons.auto_awesome_rounded,
    ),
    (
      label: 'Settings',
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
    ),
  ];

  void _go(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (wide) {
      return Scaffold(
        body: LiquidGlassBackdrop(
          child: Row(
            children: [
              _SideNav(currentIndex: navigationShell.currentIndex, onSelect: _go),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: colors.border.withValues(alpha: 0.7),
              ),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      extendBody: true,
      body: LiquidGlassBackdrop(child: navigationShell),
      bottomNavigationBar: LiquidGlassTabBar(
        destinations: destinations,
        selectedIndex: navigationShell.currentIndex,
        onSelect: _go,
      ),
    );
  }
}

class _SideNav extends StatelessWidget {
  const _SideNav({required this.currentIndex, required this.onSelect});

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: 256,
      child: GlassSurface(
        radius: 0,
        useBlur: true,
        blur: 14,
        showShadow: false,
        borderWidth: 0,
        tintColor: context.isDark
            ? const Color(0xFF141418).withValues(alpha: 0.65)
            : const Color(0xFFFFFFFF).withValues(alpha: 0.54),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 18),
        child: SafeArea(
          right: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 6, bottom: 22),
                child: BrandWordmark(badgeSize: 34, fontSize: 20),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: GlassSurface(
                  radius: AppRadius.md,
                  blur: 16,
                  showShadow: false,
                  tintColor: colors.accentSoft.withValues(alpha: 0.82),
                  borderColor: colors.accent.withValues(alpha: 0.25),
                  onTap: () => onSelect(0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.add_rounded,
                        size: 20,
                        color: colors.accentStrong,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'New Chat',
                        style: TextStyle(
                          fontFamily: AppTheme.fontSans,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.accentStrong,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (var i = 1; i < AppShell.destinations.length; i++) ...[
                _SideNavItem(
                  destination: AppShell.destinations[i],
                  selected: i == currentIndex,
                  onTap: () => onSelect(i),
                ),
                const SizedBox(height: 4),
              ],
              const Spacer(),
              GlassCard(
                radius: AppRadius.md,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 15,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'On-device AI · Private',
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.inkSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final ({String label, IconData icon, IconData selectedIcon}) destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? (context.isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.85))
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
            decoration: selected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: context.glassRimBright, width: 0.8),
                  )
                : null,
            child: Row(
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 19.5,
                  color: selected ? colors.accentStrong : colors.inkSecondary,
                ),
                const SizedBox(width: 11),
                Text(
                  destination.label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontSans,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? colors.ink : colors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
