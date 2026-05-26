import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/success_receipt.dart';
import '../../../data/models/transaction.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../providers/cart_provider.dart';

class MiniAppCheckoutScreen extends ConsumerStatefulWidget {
  const MiniAppCheckoutScreen({
    super.key,
    required this.cartProvider,
    required this.title,
  });

  final StateNotifierProvider<CartNotifier, List<CartItem>> cartProvider;
  final String title;

  @override
  ConsumerState<MiniAppCheckoutScreen> createState() =>
      _MiniAppCheckoutScreenState();
}

class _MiniAppCheckoutScreenState extends ConsumerState<MiniAppCheckoutScreen> {
  bool _processing = false;
  bool _success = false;
  String? _reference;

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(widget.cartProvider);
    final subtotal = ref.read(widget.cartProvider.notifier).subtotal;

    if (_success) {
      return Scaffold(
        body: SuccessReceipt(
          title: widget.title,
          amount: subtotal,
          reference: _reference ?? 'BP-MINI',
          subtitle: AppConfig.walletPaidNote,
          primaryActionLabel: 'Done',
          onPrimaryAction: () {
            ref.read(widget.cartProvider.notifier).clear();
            context.pop();
            context.pop();
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            children: [
              ...cart.map(
                (i) => ListTile(
                  title: Text('${i.name} × ${i.quantity}'),
                  trailing: Text(CurrencyFormatter.format(i.total)),
                ),
              ),
              const Divider(),
              ListTile(
                title: const Text(
                  'Total',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: Text(
                  CurrencyFormatter.format(subtotal),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Pay with wallet (demo)',
                onPressed: cart.isEmpty ? null : _pay,
              ),
            ],
          ),
          if (_processing) const LoadingOverlay(message: 'Processing...'),
        ],
      ),
    );
  }

  Future<void> _pay() async {
    setState(() => _processing = true);
    final subtotal = ref.read(widget.cartProvider.notifier).subtotal;
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    final refId = 'BP-MINI-${DateTime.now().millisecondsSinceEpoch}';
    final txn = MockTransaction(
      id: 'txn_${DateTime.now().millisecondsSinceEpoch}',
      title: widget.title,
      subtitle: 'Mini-app purchase (demo)',
      amount: subtotal,
      isCredit: false,
      type: TransactionType.payment,
      status: TransactionStatus.completed,
      timestamp: DateTime.now(),
      reference: refId,
    );

    final ok = await ref.read(walletProvider.notifier).deduct(subtotal, txn);
    if (!mounted) return;
    setState(() {
      _processing = false;
      if (ok) {
        _success = true;
        _reference = refId;
      }
    });
  }
}
