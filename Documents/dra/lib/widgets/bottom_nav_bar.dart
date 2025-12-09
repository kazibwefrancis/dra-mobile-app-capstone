import 'package:flutter/material.dart';

/// A simple reusable bottom navigation bar widget.
///
/// Usage: put `BottomNavBar(activeIndex: 0, onTap: (i) { ... })` into
/// `Scaffold.bottomNavigationBar`.
class BottomNavBar extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int>? onTap;

  const BottomNavBar({
    Key? key,
    this.activeIndex = 0,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                label: 'Home',
                isActive: activeIndex == 0,
                index: 0,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.volunteer_activism_outlined,
                label: 'Donate',
                isActive: activeIndex == 1,
                index: 1,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.location_on_outlined,
                label: 'Track donation',
                isActive: activeIndex == 2,
                index: 2,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.public_outlined,
                label: 'Impact',
                isActive: activeIndex == 3,
                index: 3,
                onTap: onTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final int index;
  final ValueChanged<int>? onTap;

  const _NavItem({
    Key? key,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.index,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = isActive ? const Color(0xFF4DB8AC) : const Color(0xFF8E8E93);
    return GestureDetector(
      onTap: () => onTap?.call(index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 26,
            color: color,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
