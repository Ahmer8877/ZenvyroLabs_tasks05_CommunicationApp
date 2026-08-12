import 'package:flutter/material.dart';
import '../utils/theme.dart';

class BottomNavEntry {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const BottomNavEntry({required this.icon, required this.activeIcon, required this.label});
}

/// A floating, pill-shaped bottom navigation bar with an animated
/// gradient indicator that slides between tabs - replaces the default
/// flat Material BottomNavigationBar for a more distinctive look.
class AnimatedBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<BottomNavEntry> items;

  const AnimatedBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(32), // pill shape
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.35 : 0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / items.length;

              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    left: currentIndex * itemWidth,
                    top: 8,
                    bottom: 8,
                    width: itemWidth,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        gradient: AppGradients.duskToDawn,
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(items.length, (i) {
                      final selected = i == currentIndex;
                      final entry = items[i];
                      return Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => onTap(i),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: selected
                                ? Row(
                                    key: ValueKey('sel-$i'),
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(entry.activeIcon, color: Colors.white, size: 20),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          entry.label,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Center(
                                    key: ValueKey('unsel-$i'),
                                    child: Icon(
                                      entry.icon,
                                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                      size: 22,
                                    ),
                                  ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
