import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';
import '../widgets/mini_app_container.dart';

class MiniAppWebViewScreen extends StatelessWidget {
  const MiniAppWebViewScreen({super.key, required this.miniAppId});

  final String miniAppId;

  @override
  Widget build(BuildContext context) {
    return MiniAppContainer(
      title: 'Web mini-app',
      subtitle: miniAppId,
      child: EmptyState(
        icon: Icons.web_rounded,
        title: 'WebView placeholder',
        subtitle:
            'Phase 1 will load partner mini-apps in a secure WebView container.',
        actionLabel: 'Back',
        onAction: () => Navigator.of(context).pop(),
      ),
    );
  }
}
