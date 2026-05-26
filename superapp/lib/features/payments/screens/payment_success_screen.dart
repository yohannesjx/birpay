import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/success_receipt.dart';
import '../providers/payment_provider.dart';

class PaymentSuccessScreen extends ConsumerWidget {
  const PaymentSuccessScreen({super.key, this.isSendFlow = false});

  final bool isSendFlow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payment = ref.watch(paymentProvider);
    final merchant = payment.merchant;
    final contact = payment.selectedContact;

    final title = isSendFlow
        ? 'Sent to ${contact?.name ?? "contact"}'
        : merchant?.name ?? 'Payment';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(isSendFlow ? 'Transfer complete' : 'Receipt'),
      ),
      body: SuccessReceipt(
        title: title,
        amount: payment.amount,
        reference: payment.lastReference ?? 'BP-DEMO',
        subtitle: isSendFlow ? 'P2P transfer (demo)' : merchant?.address,
        details: {
          if (payment.note.isNotEmpty) 'Note': payment.note,
          'Status': 'Completed (demo)',
        },
        primaryActionLabel: 'Done',
        onPrimaryAction: () {
          ref.read(paymentProvider.notifier).reset();
          context.go('/home');
        },
        secondaryActionLabel: 'View history',
        onSecondaryAction: () {
          ref.read(paymentProvider.notifier).reset();
          context.push('/transactions');
        },
      ),
    );
  }
}
