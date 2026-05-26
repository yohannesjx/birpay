import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/app_theme.dart';
import '../constants/app_constants.dart';
import '../utils/currency_formatter.dart';
import 'custom_card.dart';
import 'primary_button.dart';

class SuccessReceipt extends StatelessWidget {
  const SuccessReceipt({
    super.key,
    required this.title,
    required this.amount,
    required this.reference,
    this.subtitle,
    this.details = const {},
    this.primaryActionLabel = 'Done',
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final String title;
  final double amount;
  final String reference;
  final String? subtitle;
  final Map<String, String> details;
  final String primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppColors.success,
              size: 40,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Payment successful',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Demo receipt — no real transaction',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          Text(
            CurrencyFormatter.format(amount),
            style: Theme.of(
              context,
            ).textTheme.headlineLarge?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (subtitle != null)
            Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 24),
          CustomCard(
            child: Column(
              children: [
                _detailRow(context, 'Reference', reference),
                _detailRow(
                  context,
                  'Date',
                  DateFormat('MMM d, yyyy · HH:mm').format(DateTime.now()),
                ),
                ...details.entries.map(
                  (e) => _detailRow(context, e.key, e.value),
                ),
              ],
            ),
          ),
          const Spacer(),
          PrimaryButton(label: primaryActionLabel, onPressed: onPrimaryAction),
          if (secondaryActionLabel != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onSecondaryAction,
              child: Text(secondaryActionLabel!),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Flexible(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
