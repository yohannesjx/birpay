import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/app_theme.dart';
import '../../data/models/transaction.dart';
import '../constants/app_constants.dart';
import '../utils/currency_formatter.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction, this.onTap});

  final MockTransaction transaction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isFailed = transaction.status == TransactionStatus.failed;
    final amountColor = isFailed
        ? AppColors.error
        : transaction.isCredit
        ? AppColors.success
        : Theme.of(context).colorScheme.onSurface;

    final prefix = transaction.isCredit ? '+' : '-';
    final time = DateFormat('MMM d · HH:mm').format(transaction.timestamp);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: 2,
      ),
      leading: CircleAvatar(
        backgroundColor: _iconColor(transaction).withValues(alpha: 0.12),
        child: Icon(
          _icon(transaction),
          color: _iconColor(transaction),
          size: 20,
        ),
      ),
      title: Text(
        transaction.title,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '$time · ${transaction.subtitle}',
        style: Theme.of(context).textTheme.bodySmall,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '$prefix${CurrencyFormatter.format(transaction.amount)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: amountColor,
            ),
          ),
          if (isFailed)
            Text(
              'Failed',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.error,
                fontSize: 10,
              ),
            ),
        ],
      ),
    );
  }

  IconData _icon(MockTransaction t) => switch (t.type) {
    TransactionType.payment => Icons.qr_code_scanner_rounded,
    TransactionType.transfer => Icons.swap_horiz_rounded,
    TransactionType.topUp => Icons.add_card_rounded,
    TransactionType.withdrawal => Icons.account_balance_wallet_rounded,
    TransactionType.refund => Icons.replay_rounded,
    TransactionType.billPay => Icons.receipt_long_rounded,
  };

  Color _iconColor(MockTransaction t) => switch (t.type) {
    TransactionType.payment => AppColors.primary,
    TransactionType.transfer => const Color(0xFF2D6A9F),
    TransactionType.topUp => AppColors.success,
    TransactionType.withdrawal => AppColors.warning,
    TransactionType.refund => AppColors.accent,
    TransactionType.billPay => const Color(0xFF7B4BB7),
  };
}
