import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/success_receipt.dart';
import '../../../data/mock_data.dart';
import '../../../data/models/transaction.dart';
import '../../../data/models/utility_provider.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../widgets/mini_app_container.dart';

class BillsMiniAppScreen extends ConsumerStatefulWidget {
  const BillsMiniAppScreen({super.key});

  @override
  ConsumerState<BillsMiniAppScreen> createState() => _BillsMiniAppScreenState();
}

class _BillsMiniAppScreenState extends ConsumerState<BillsMiniAppScreen> {
  MockUtilityProvider? _provider;
  final _accountController = TextEditingController();
  final _amountController = TextEditingController(text: '450');
  bool _processing = false;
  bool _success = false;
  String? _reference;

  @override
  void dispose() {
    _accountController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_success) {
      return Scaffold(
        appBar: AppBar(),
        body: SuccessReceipt(
          title: _provider?.name ?? 'Bill paid',
          amount: double.tryParse(_amountController.text) ?? 0,
          reference: _reference ?? 'BP-BILL',
          subtitle: 'Utility payment (demo)',
          primaryActionLabel: 'Done',
          onPrimaryAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    if (_provider == null) {
      return MiniAppContainer(
        title: 'BirBills',
        subtitle: 'ብርቢልስ',
        child: ListView.builder(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          itemCount: MockData.utilityProviders.length,
          itemBuilder: (_, i) {
            final p = MockData.utilityProviders[i];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(p.colorValue).withValues(alpha: 0.15),
                  child: Icon(
                    IconData(p.iconCodePoint, fontFamily: 'MaterialIcons'),
                    color: Color(p.colorValue),
                  ),
                ),
                title: Text(p.name),
                subtitle: Text('${p.category} · ${p.nameAm}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => setState(() => _provider = p),
              ),
            );
          },
        ),
      );
    }

    return MiniAppContainer(
      title: _provider!.name,
      subtitle: _provider!.nameAm,
      onBack: () => setState(() => _provider = null),
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            children: [
              TextField(
                controller: _accountController,
                decoration: InputDecoration(
                  labelText: 'Account / customer number',
                  hintText: _provider!.sampleAccountHint,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount (ETB)',
                  prefixText: 'ETB ',
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(label: 'Pay bill (demo)', onPressed: _pay),
            ],
          ),
          if (_processing) const LoadingOverlay(),
        ],
      ),
    );
  }

  Future<void> _pay() async {
    setState(() => _processing = true);
    final amount = double.tryParse(_amountController.text) ?? 0;
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    final refId = 'BP-BILL-${DateTime.now().millisecondsSinceEpoch}';
    final txn = MockTransaction(
      id: 'txn_${DateTime.now().millisecondsSinceEpoch}',
      title: _provider!.name,
      subtitle: 'Bill payment (demo)',
      amount: amount,
      isCredit: false,
      type: TransactionType.billPay,
      status: TransactionStatus.completed,
      timestamp: DateTime.now(),
      reference: refId,
    );

    final ok = await ref.read(walletProvider.notifier).deduct(amount, txn);
    if (!mounted) return;
    setState(() {
      _processing = false;
      if (ok) {
        _success = true;
        _reference = refId;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Insufficient balance (demo)')),
        );
      }
    });
  }
}
