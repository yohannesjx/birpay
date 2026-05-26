import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_config.dart';

/// Wraps native demo mini-apps with consistent chrome and demo labeling.
class MiniAppContainer extends StatelessWidget {
  const MiniAppContainer({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions,
    this.onBack,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget>? actions;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: onBack,
              )
            : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18)),
            if (subtitle != null)
              Text(
                subtitle!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
          ],
        ),
        actions: actions,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: AppColors.accentSoft.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 1,
            ),
            child: Text(
              AppConfig.walletPayNote,
              style: const TextStyle(fontSize: 11, color: AppColors.accent),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
