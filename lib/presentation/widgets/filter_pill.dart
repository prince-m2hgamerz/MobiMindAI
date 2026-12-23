import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Selectable frosted Liquid Glass filter pill used for category,
/// compatibility, and sort filters.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.isDark;
    final bg = selected
        ? (isDark ? colors.ink : colors.ink)
        : (isDark
              ? const Color(0xFF1B1B20).withValues(alpha: 0.78)
              : const Color(0xFFFFFFFF).withValues(alpha: 0.78));
    final border = selected
        ? colors.ink
        : (isDark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.92));
    final fg = selected ? colors.background : colors.inkSecondary;

    return Semantics(
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: selected ? (isDark ? 0.28 : 0.10) : (isDark ? 0.22 : 0.04),
              ),
              blurRadius: selected ? 10 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            side: BorderSide(color: border, width: 0.9),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13.5, vertical: 8.5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 14.5,
                      color: selected ? colors.background : colors.accentStrong,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppTheme.fontSans,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? colors.background : colors.ink,
                      height: 1.15,
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? colors.background.withValues(alpha: 0.18)
                            : colors.surfaceAlt,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontFamily: AppTheme.fontSans,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: selected ? colors.background : fg,
                          height: 1.2,
                        ),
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
