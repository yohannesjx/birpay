import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/mock_data.dart';
import '../../../data/models/bank_card.dart';
import '../../../data/models/transaction.dart';

class WalletState {
  const WalletState({
    required this.balance,
    required this.transactions,
    required this.bankCards,
    this.isProcessing = false,
  });

  final double balance;
  final List<MockTransaction> transactions;
  final List<MockBankCard> bankCards;
  final bool isProcessing;

  WalletState copyWith({
    double? balance,
    List<MockTransaction>? transactions,
    List<MockBankCard>? bankCards,
    bool? isProcessing,
  }) {
    return WalletState(
      balance: balance ?? this.balance,
      transactions: transactions ?? this.transactions,
      bankCards: bankCards ?? this.bankCards,
      isProcessing: isProcessing ?? this.isProcessing,
    );
  }
}

class WalletNotifier extends StateNotifier<WalletState> {
  WalletNotifier()
    : super(
        WalletState(
          balance: MockData.walletBalance,
          transactions: List.from(MockData.transactions),
          bankCards: List.from(MockData.bankCards),
        ),
      );

  Future<bool> deduct(double amount, MockTransaction transaction) async {
    if (amount > state.balance) return false;
    state = state.copyWith(isProcessing: true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    state = state.copyWith(
      balance: state.balance - amount,
      transactions: [transaction, ...state.transactions],
      isProcessing: false,
    );
    return true;
  }

  Future<void> addCredit(double amount, MockTransaction transaction) async {
    state = state.copyWith(isProcessing: true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    state = state.copyWith(
      balance: state.balance + amount,
      transactions: [transaction, ...state.transactions],
      isProcessing: false,
    );
  }

  Future<void> mockTopUp(double amount) async {
    final txn = MockTransaction(
      id: 'txn_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Wallet top-up',
      subtitle: 'Demo top-up',
      amount: amount,
      isCredit: true,
      type: TransactionType.topUp,
      status: TransactionStatus.completed,
      timestamp: DateTime.now(),
      reference: 'BP-DEMO-${DateTime.now().millisecondsSinceEpoch}',
    );
    await addCredit(amount, txn);
  }
}

final walletProvider = StateNotifierProvider<WalletNotifier, WalletState>(
  (ref) => WalletNotifier(),
);

final walletBalanceProvider = Provider<double>(
  (ref) => ref.watch(walletProvider).balance,
);
