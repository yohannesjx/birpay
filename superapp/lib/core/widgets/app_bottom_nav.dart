import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex});

  final int currentIndex;

  static const _tabs = [
    ('Home', Icons.home_outlined, Icons.home_rounded, '/home'),
    (
      'Wallet',
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet_rounded,
      '/wallet',
    ),
    (
      'Services',
      Icons.grid_view_outlined,
      Icons.grid_view_rounded,
      '/services',
    ),
    (
      'Messages',
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
      '/messages',
    ),
    ('Profile', Icons.person_outline_rounded, Icons.person_rounded, '/profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final tab = _tabs[i];
              final selected = i == currentIndex;
              final color = selected
                  ? AppColors.primary
                  : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary);

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (i != currentIndex) context.go(tab.$4);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildIcon(tab, selected, color, i),
                      const SizedBox(height: 3),
                      Text(
                        tab.$1,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(
    (String, IconData, IconData, String) tab,
    bool selected,
    Color color,
    int index,
  ) {
    final icon = Icon(selected ? tab.$3 : tab.$2, color: color, size: 24);

    if (index == 3) {
      return Badge(
        isLabelVisible: true,
        label: const Text('2', style: TextStyle(fontSize: 9)),
        child: icon,
      );
    }
    return icon;
  }
}
