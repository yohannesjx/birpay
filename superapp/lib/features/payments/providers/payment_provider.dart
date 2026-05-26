import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/mock_data.dart';
import '../../../data/models/contact.dart';
import '../../../data/models/merchant.dart';
import '../../../data/models/transaction.dart';
import '../../wallet/providers/wallet_provider.dart';

enum PaymentFlowStatus {
  idle,
  scanning,
  scanned,
  confirming,
  processing,
  success,
  failed,
}

class PaymentState {
  const PaymentState({
    this.status = PaymentFlowStatus.idle,
    this.merchant,
    this.amount = 0,
    this.note = '',
    this.selectedContact,
    this.errorMessage,
    this.lastReference,
    this.simulateFailure = false,
  });

  final PaymentFlowStatus status;
  final MockMerchant? merchant;
  final double amount;
  final String note;
  final MockContact? selectedContact;
  final String? errorMessage;
  final String? lastReference;
  final bool simulateFailure;

  PaymentState copyWith({
    PaymentFlowStatus? status,
    MockMerchant? merchant,
    double? amount,
    String? note,
    MockContact? selectedContact,
    String? errorMessage,
    String? lastReference,
    bool? simulateFailure,
    bool clearContact = false,
    bool clearMerchant = false,
  }) {
    return PaymentState(
      status: status ?? this.status,
      merchant: clearMerchant ? null : (merchant ?? this.merchant),
      amount: amount ?? this.amount,
      note: note ?? this.note,
      selectedContact: clearContact
          ? null
          : (selectedContact ?? this.selectedContact),
      errorMessage: errorMessage,
      lastReference: lastReference ?? this.lastReference,
      simulateFailure: simulateFailure ?? this.simulateFailure,
    );
  }
}

class PaymentNotifier extends StateNotifier<PaymentState> {
  PaymentNotifier(this._ref) : super(const PaymentState());

  final Ref _ref;

  void startQrScan() {
    state = const PaymentState(status: PaymentFlowStatus.scanning);
  }

  Future<void> completeQrScan({bool simulateFailure = false}) async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    state = PaymentState(
      status: PaymentFlowStatus.scanned,
      merchant: MockData.qrScanMerchant,
      amount: 185.50,
      simulateFailure: simulateFailure,
    );
  }

  void setAmount(double amount) {
    state = state.copyWith(amount: amount);
  }

  void setNote(String note) {
    state = state.copyWith(note: note);
  }

  void confirmPayment() {
    state = state.copyWith(status: PaymentFlowStatus.confirming);
  }

  Future<MockTransaction?> processPayment() async {
    state = state.copyWith(status: PaymentFlowStatus.processing);
    await Future<void>.delayed(const Duration(milliseconds: 1500));

    if (state.simulateFailure) {
      state = state.copyWith(
        status: PaymentFlowStatus.failed,
        errorMessage:
            'Payment declined (demo). Insufficient balance or network error.',
      );
      return null;
    }

    final ref = 'BP-${DateTime.now().millisecondsSinceEpoch}';
    final merchant = state.merchant;
    final txn = MockTransaction(
      id: 'txn_${DateTime.now().millisecondsSinceEpoch}',
      title: merchant?.name ?? state.selectedContact?.name ?? 'Payment',
      subtitle: state.selectedContact != null
          ? 'Transfer to ${state.selectedContact!.name}'
          : 'QR payment · ${merchant?.address ?? 'Demo'}',
      amount: state.amount,
      isCredit: false,
      type: state.selectedContact != null
          ? TransactionType.transfer
          : TransactionType.payment,
      status: TransactionStatus.completed,
      timestamp: DateTime.now(),
      reference: ref,
      merchantId: merchant?.id,
      contactName: state.selectedContact?.name,
    );

    final wallet = _ref.read(walletProvider.notifier);
    final success = await wallet.deduct(state.amount, txn);
    if (!success) {
      state = state.copyWith(
        status: PaymentFlowStatus.failed,
        errorMessage: 'Insufficient wallet balance (demo).',
      );
      return null;
    }

    state = state.copyWith(
      status: PaymentFlowStatus.success,
      lastReference: ref,
    );
    return txn;
  }

  void selectContact(MockContact contact) {
    state = PaymentState(
      status: PaymentFlowStatus.idle,
      selectedContact: contact,
    );
  }

  void reset() {
    state = const PaymentState();
  }
}

final paymentProvider = StateNotifierProvider<PaymentNotifier, PaymentState>(
  (ref) => PaymentNotifier(ref),
);
