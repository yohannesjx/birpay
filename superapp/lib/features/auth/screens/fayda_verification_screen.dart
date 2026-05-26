import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../providers/auth_provider.dart';

class FaydaVerificationScreen extends ConsumerStatefulWidget {
  const FaydaVerificationScreen({super.key});

  @override
  ConsumerState<FaydaVerificationScreen> createState() =>
      _FaydaVerificationScreenState();
}

class _FaydaVerificationScreenState
    extends ConsumerState<FaydaVerificationScreen> {
  static const _steps = [
    'Checking Fayda ID',
    'Sending OTP confirmation',
    'Verifying identity',
    'Creating ${AppConfig.appName} profile',
  ];

  int _activeStep = 0;
  bool _complete = false;

  @override
  void initState() {
    super.initState();
    _runMockFlow();
  }

  Future<void> _runMockFlow() async {
    for (var i = 0; i < _steps.length; i++) {
      if (!mounted) return;
      setState(() => _activeStep = i);
      await Future<void>.delayed(Duration(milliseconds: 900 + i * 200));
    }
    if (!mounted) return;
    setState(() => _complete = true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Fayda verification'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Column(
            children: [
              if (!_complete) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: 72,
                  height: 72,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.primary,
                    value: (_activeStep + 1) / _steps.length,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Verifying with Fayda',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Demo — mock national ID check',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 28),
                Expanded(
                  child: CustomCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      children: List.generate(_steps.length, (i) {
                        return _StepRow(
                          label: _steps[i],
                          index: i,
                          activeStep: _activeStep,
                          complete: _complete,
                        );
                      }),
                    ),
                  ),
                ),
              ] else ...[
                const Spacer(),
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.success,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Identity verified',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Your ${AppConfig.appName} wallet is ready, ${auth.phone.isNotEmpty ? auth.phone : "demo user"}.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                CustomCard(
                  child: Column(
                    children: [
                      _SuccessRow(
                        icon: Icons.badge_outlined,
                        label: 'Fayda ID',
                        value: auth.faydaFin.isNotEmpty
                            ? '•••• ${auth.faydaFin.substring(auth.faydaFin.length > 4 ? auth.faydaFin.length - 4 : 0)}'
                            : 'Linked (demo)',
                      ),
                      const Divider(height: 20),
                      const _SuccessRow(
                        icon: Icons.verified_user_outlined,
                        label: 'KYC level',
                        value: 'Full KYC (demo)',
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                PrimaryButton(
                  label: 'Enter ${AppConfig.appName}',
                  onPressed: () {
                    ref.read(authProvider.notifier).completeFaydaVerification();
                    context.go('/home');
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.label,
    required this.index,
    required this.activeStep,
    required this.complete,
  });

  final String label;
  final int index;
  final int activeStep;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final done = complete || index < activeStep;
    final active = !complete && index == activeStep;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: done
                ? const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                    size: 28,
                  )
                : active
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.radio_button_unchecked,
                    color: Theme.of(context).disabledColor,
                    size: 24,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: active || done ? FontWeight.w600 : FontWeight.w400,
                color: active || done
                    ? Theme.of(context).colorScheme.onSurface
                    : Theme.of(context).disabledColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessRow extends StatelessWidget {
  const _SuccessRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
