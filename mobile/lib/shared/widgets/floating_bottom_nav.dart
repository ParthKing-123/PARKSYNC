import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Exact Floating Charcoal Pill Bottom Navigation Bar matching the UI screenshots:
/// 5 tabs: Home, Map, Bookings (P), Vehicles (car), Profile (person)
/// Active item sits inside a vibrant ParkSync Yellow circle.
class FloatingBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<GlobalKey>? itemKeys;

  const FloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.itemKeys,
  });

  GlobalKey? _keyAt(int i) =>
      (itemKeys != null && i < itemKeys!.length) ? itemKeys![i] : null;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppTheme.charcoal,
            borderRadius: BorderRadius.circular(36),
            boxShadow: AppTheme.floatingShadow,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _NavItem(
                key: _keyAt(0),
                selected: currentIndex == 0,
                onTap: () => onTap(0),
                iconBuilder: (color) => Icon(
                  currentIndex == 0 ? Icons.home_rounded : Icons.home_outlined,
                  color: color,
                  size: 24,
                ),
              ),
              _NavItem(
                key: _keyAt(1),
                selected: currentIndex == 1,
                onTap: () => onTap(1),
                iconBuilder: (color) => Icon(
                  currentIndex == 1 ? Icons.map_rounded : Icons.map_outlined,
                  color: color,
                  size: 23,
                ),
              ),
              _NavItem(
                key: _keyAt(2),
                selected: currentIndex == 2,
                onTap: () => onTap(2),
                iconBuilder: (color) => Text(
                  'P',
                  style: GoogleFonts.plusJakartaSans(
                    color: color,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
              ),
              _NavItem(
                key: _keyAt(3),
                selected: currentIndex == 3,
                onTap: () => onTap(3),
                iconBuilder: (color) => Icon(
                  currentIndex == 3
                      ? Icons.directions_car_rounded
                      : Icons.directions_car_outlined,
                  color: color,
                  size: 23,
                ),
              ),
              _NavItem(
                key: _keyAt(4),
                selected: currentIndex == 4,
                onTap: () => onTap(4),
                iconBuilder: (color) => Icon(
                  currentIndex == 4 ? Icons.person_rounded : Icons.person_outline_rounded,
                  color: color,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget Function(Color color) iconBuilder;

  const _NavItem({
    super.key,
    required this.selected,
    required this.onTap,
    required this.iconBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: selected ? AppTheme.yellow : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: iconBuilder(
            selected ? AppTheme.ink : const Color(0xFFD1D5DB),
          ),
        ),
      ),
    );
  }
}
