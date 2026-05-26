import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/transaction_tile.dart';
import '../../wallet/providers/wallet_provider.dart';

class TransactionHistoryScreen extends ConsumerWidget {
  const TransactionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(walletProvider).transactions;

    return Scaffold(
      appBar: AppBar(title: const Text('Transaction history')),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: transactions.length,
        separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
        itemBuilder: (_, i) {
          final t = transactions[i];
          return TransactionTile(
            transaction: t,
            onTap: () => context.push('/transactions/${t.id}'),
          );
        },
      ),
    );
  }
}
