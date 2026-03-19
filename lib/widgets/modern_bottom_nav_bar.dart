import 'package:flutter/material.dart';
import 'dart:ui';

import '../constants/colors.dart';

class ModernBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onTap;

  const ModernBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              color: isDark
                  ? theme.cardColor.withOpacity(0.4)
                  : Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isDark
                    ? Colors.white.withOpacity(0.15)
                    : Colors.white.withOpacity(0.8),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ModernNavItem(
                  icon: Icons.home_rounded,
                  isActive: selectedIndex == 0,
                  onTap: () => onTap(0),
                ),
                _ModernNavItem(
                  icon: Icons.map_rounded,
                  isActive: selectedIndex == 1,
                  onTap: () => onTap(1),
                ),
                _ModernNavItem(
                  icon: Icons.auto_awesome_rounded,
                  isActive: selectedIndex == 2,
                  onTap: () => onTap(2),
                ),
                _ModernNavItem(
                  icon: Icons.bookmark_rounded,
                  isActive: selectedIndex == 3,
                  onTap: () => onTap(3),
                ),
                _ModernNavItem(
                  icon: Icons.account_balance_wallet_rounded,
                  isActive: selectedIndex == 4,
                  onTap: () => onTap(4),
                ),
                _ModernNavItem(
                  icon: Icons.forum_rounded,
                  isActive: selectedIndex == 5,
                  onTap: () => onTap(5),
                ),
                _ModernNavItem(
                  icon: Icons.security_rounded, // Added safety icon
                  isActive: selectedIndex == 6,
                  onTap: () => onTap(6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModernNavItem extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _ModernNavItem({
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive ? customBlue.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          boxShadow: isActive ? [
            BoxShadow(
              color: customBlue.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 1,
            )
          ] : null,
        ),
        child: Icon(
          icon,
          color: isActive ? customBlue : Colors.grey.withOpacity(0.8),
          size: 26,
        ),
      ),
    );
  }
}
