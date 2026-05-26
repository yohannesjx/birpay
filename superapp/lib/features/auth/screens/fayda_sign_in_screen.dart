import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../providers/auth_provider.dart';

class FaydaSignInScreen extends ConsumerStatefulWidget {
  const FaydaSignInScreen({super.key});

  @override
  ConsumerState<FaydaSignInScreen> createState() => _FaydaSignInScreenState();
}

class _FaydaSignInScreenState extends ConsumerState<FaydaSignInScreen> {
  final _finController = TextEditingController();
  final _phoneController = TextEditingController(text: '+251 91 ');

  @override
  void dispose() {
    _finController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.fingerprint_rounded,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppConstants.appName,
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Continue with Fayda',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: AppColors.primary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Use your Fayda digital ID to securely verify your identity and create your ${AppConfig.appName} wallet.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            CustomCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fayda ID / FIN',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _finController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. 12345678901234',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[0-9A-Za-z\-]'),
                      ),
                    ],
                    onChanged: ref.read(authProvider.notifier).setFaydaFin,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Mobile number',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '+251 9XX XXX XXXX',
                      prefixIcon: Icon(Icons.phone_rounded),
                    ),
                    onChanged: (v) =>
                        ref.read(authProvider.notifier).setPhone(v),
                  ),
                ],
              ),
            ),
            if (auth.error != null) ...[
              const SizedBox(height: 12),
              Text(auth.error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Continue with Fayda',
              icon: Icons.arrow_forward_rounded,
              isLoading: auth.isLoading,
              onPressed: () async {
                await ref
                    .read(authProvider.notifier)
                    .submitFaydaSignIn(
                      fin: _finController.text,
                      phone: _phoneController.text,
                    );
              },
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Continue with phone only',
              onPressed: () {
                ref.read(authProvider.notifier).usePhoneOnlySignIn();
                context.go('/login');
              },
            ),
            const SizedBox(height: 20),
            CustomCard(
              color: isDark
                  ? AppColors.accent.withValues(alpha: 0.08)
                  : AppColors.accentSoft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: AppColors.accent,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your Fayda verification is simulated in this prototype. '
                      '${AppConfig.appName} does not connect to real Fayda systems in Phase 0.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.accent
                            : const Color(0xFF744210),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                AppConstants.demoDisclaimer,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
