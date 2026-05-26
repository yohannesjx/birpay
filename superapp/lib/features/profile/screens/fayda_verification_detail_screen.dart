import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/custom_card.dart';
import '../../auth/providers/auth_provider.dart';

class FaydaVerificationDetailScreen extends ConsumerWidget {
  const FaydaVerificationDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fayda = ref.watch(faydaIdentityProvider);
    final user = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Verification details')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          CustomCard(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: AppColors.success,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fayda.kycStatusLabel,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        fayda.kycLevel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Fayda identity',
            children: [
              _DetailRow(
                label: 'Fayda linked',
                value: fayda.faydaLinked ? 'Yes' : 'No',
                valueColor: fayda.faydaLinked ? AppColors.success : null,
              ),
              _DetailRow(label: 'Fayda ID', value: fayda.faydaIdMasked),
              _DetailRow(label: 'Verified name', value: fayda.verifiedName),
              _DetailRow(label: 'Name (Amharic)', value: fayda.verifiedNameAm),
              _DetailRow(label: 'Verified phone', value: fayda.verifiedPhone),
              _DetailRow(
                label: 'Verification date',
                value: DateFormat('d MMM yyyy').format(fayda.verificationDate),
              ),
              _DetailRow(
                label: 'Reference',
                value: fayda.verificationReference,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Account limits (demo)',
            children: [
              _DetailRow(
                label: 'Daily limit',
                value: CurrencyFormatter.format(user.dailyLimit),
              ),
              _DetailRow(
                label: 'Used today',
                value: CurrencyFormatter.format(user.dailyUsed),
              ),
              _DetailRow(
                label: 'Monthly limit',
                value: CurrencyFormatter.format(user.monthlyLimit),
              ),
            ],
          ),
          const SizedBox(height: 12),
          CustomCard(
            color: isDark
                ? AppColors.accent.withValues(alpha: 0.08)
                : AppColors.accentSoft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lock_outline,
                  color: AppColors.accent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppConfig.biometricDisclaimer,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      height: 1.4,
                      color: isDark
                          ? AppColors.accent
                          : const Color(0xFF744210),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
