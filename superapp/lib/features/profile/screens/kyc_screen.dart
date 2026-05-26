import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/providers/auth_provider.dart';

class KycScreen extends ConsumerWidget {
  const KycScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final fayda = ref.watch(faydaIdentityProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('KYC & Fayda')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          CustomCard(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.fingerprint_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fayda digital ID',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        fayda.faydaLinked
                            ? 'Linked · ${fayda.kycLevel}'
                            : 'Not linked',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.check_circle,
                  color: fayda.faydaLinked ? AppColors.success : Colors.grey,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CustomCard(
            child: Column(
              children: [
                _FaydaRow(
                  label: 'Fayda linked',
                  value: fayda.faydaLinked ? 'Yes' : 'No',
                ),
                _FaydaRow(label: 'KYC status', value: fayda.kycStatusLabel),
                _FaydaRow(label: 'Verification level', value: fayda.kycLevel),
                _FaydaRow(label: 'Verified name', value: fayda.verifiedName),
                _FaydaRow(label: 'Fayda ID', value: fayda.faydaIdMasked),
                _FaydaRow(
                  label: 'Verified on',
                  value: DateFormat(
                    'd MMM yyyy',
                  ).format(fayda.verificationDate),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CustomCard(
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  color: AppColors.success,
                  size: 40,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${AppConfig.appName} status: ${user.kycLabel}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Wallet limits apply (demo)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Account limits (demo)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          _LimitRow(
            label: 'Daily limit',
            value: CurrencyFormatter.format(user.dailyLimit),
          ),
          _LimitRow(
            label: 'Used today',
            value: CurrencyFormatter.format(user.dailyUsed),
          ),
          _LimitRow(
            label: 'Monthly limit',
            value: CurrencyFormatter.format(user.monthlyLimit),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'View verification details',
            icon: Icons.chevron_right_rounded,
            onPressed: () => context.push('/fayda/details'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('KYC update is mock only')),
              );
            },
            child: const Text('Update documents (demo)'),
          ),
        ],
      ),
    );
  }
}

class _FaydaRow extends StatelessWidget {
  const _FaydaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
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
      ),
    );
  }
}

class _LimitRow extends StatelessWidget {
  const _LimitRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
