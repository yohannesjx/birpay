import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../data/models/transaction.dart';
import '../../wallet/providers/wallet_provider.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.transactionId});

  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(walletProvider).transactions;
    MockTransaction? txn;
    for (final t in transactions) {
      if (t.id == transactionId) {
        txn = t;
        break;
      }
    }

    if (txn == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Transaction not found')),
      );
    }

    final prefix = txn.isCredit ? '+' : '-';

    return Scaffold(
      appBar: AppBar(title: const Text('Receipt')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          const SizedBox(height: 16),
          Center(
            child: Text(
              '$prefix${CurrencyFormatter.format(txn.amount)}',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: txn.isCredit ? AppColors.success : AppColors.primary,
              ),
            ),
          ),
          Center(
            child: Text(
              txn.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 24),
          CustomCard(
            child: Column(
              children: [
                _row(context, 'Status', txn.status.name),
                _row(context, 'Type', txn.type.name),
                _row(
                  context,
                  'Date',
                  DateFormat('MMM d, yyyy · HH:mm').format(txn.timestamp),
                ),
                if (txn.reference != null)
                  _row(context, 'Reference', txn.reference!),
                _row(context, 'Details', txn.subtitle),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Demo receipt — no real transaction',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
