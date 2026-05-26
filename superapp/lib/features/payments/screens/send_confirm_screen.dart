import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/amount_input.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/primary_button.dart';
import '../providers/payment_provider.dart';

class SendConfirmScreen extends ConsumerStatefulWidget {
  const SendConfirmScreen({super.key});

  @override
  ConsumerState<SendConfirmScreen> createState() => _SendConfirmScreenState();
}

class _SendConfirmScreenState extends ConsumerState<SendConfirmScreen> {
  final _amountController = TextEditingController(text: '500');

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final payment = ref.watch(paymentProvider);
    final contact = payment.selectedContact;
    final isProcessing = payment.status == PaymentFlowStatus.processing;

    return Scaffold(
      appBar: AppBar(title: const Text('Send money')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text(contact?.initials ?? '?')),
                title: Text(contact?.name ?? ''),
                subtitle: Text(contact?.phone ?? ''),
              ),
              const SizedBox(height: 16),
              AmountInput(
                controller: _amountController,
                onChanged: (v) {
                  ref
                      .read(paymentProvider.notifier)
                      .setAmount(double.tryParse(v) ?? 0);
                },
              ),
              const SizedBox(height: 12),
              QuickAmountChips(
                amounts: const [100, 200, 500, 1000],
                onSelected: (a) {
                  _amountController.text = a.toStringAsFixed(0);
                  ref.read(paymentProvider.notifier).setAmount(a);
                },
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Send (demo)',
                onPressed: () async {
                  final amount = double.tryParse(_amountController.text) ?? 0;
                  ref.read(paymentProvider.notifier).setAmount(amount);
                  final txn = await ref
                      .read(paymentProvider.notifier)
                      .processPayment();
                  if (!context.mounted) return;
                  if (txn != null) {
                    context.go('/send/success');
                  } else {
                    context.go('/pay/failed');
                  }
                },
              ),
            ],
          ),
          if (isProcessing) const LoadingOverlay(message: 'Sending money...'),
        ],
      ),
    );
  }
}
