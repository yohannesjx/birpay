import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/merchant_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../providers/payment_provider.dart';

class MerchantPaymentScreen extends ConsumerStatefulWidget {
  const MerchantPaymentScreen({super.key});

  @override
  ConsumerState<MerchantPaymentScreen> createState() =>
      _MerchantPaymentScreenState();
}

class _MerchantPaymentScreenState extends ConsumerState<MerchantPaymentScreen> {
  final _amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final payment = ref.read(paymentProvider);
    _amountController.text = payment.amount.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final payment = ref.watch(paymentProvider);
    final balance = ref.watch(walletBalanceProvider);
    final merchant = payment.merchant;
    final isProcessing = payment.status == PaymentFlowStatus.processing;

    if (merchant == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('No merchant data')),
      );
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) ref.read(paymentProvider.notifier).reset();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Confirm payment')),
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              children: [
                MerchantCard(merchant: merchant),
                const SizedBox(height: 16),
                CustomCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amount',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: AppColors.primary),
                        decoration: const InputDecoration(prefixText: 'ETB '),
                        onChanged: (v) {
                          final amount = double.tryParse(v) ?? 0;
                          ref.read(paymentProvider.notifier).setAmount(amount);
                        },
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Wallet balance: ${CurrencyFormatter.format(balance)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'e.g. Coffee for team',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                  onChanged: ref.read(paymentProvider.notifier).setNote,
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  label: 'Pay ${CurrencyFormatter.format(payment.amount)}',
                  icon: Icons.lock_rounded,
                  onPressed: () => _process(),
                ),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: 'Cancel',
                  onPressed: () {
                    ref.read(paymentProvider.notifier).reset();
                    context.go('/home');
                  },
                ),
              ],
            ),
            if (isProcessing)
              const LoadingOverlay(message: 'Processing payment...'),
          ],
        ),
      ),
    );
  }

  Future<void> _process() async {
    final amount = double.tryParse(_amountController.text) ?? 0;
    ref.read(paymentProvider.notifier).setAmount(amount);
    final txn = await ref.read(paymentProvider.notifier).processPayment();
    if (!mounted) return;
    if (txn != null) {
      context.go('/pay/success');
    } else {
      context.go('/pay/failed');
    }
  }
}
