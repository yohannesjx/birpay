enum TransactionType { payment, transfer, topUp, withdrawal, refund, billPay }

enum TransactionStatus { completed, pending, failed }

class MockTransaction {
  const MockTransaction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isCredit,
    required this.type,
    required this.status,
    required this.timestamp,
    this.reference,
    this.merchantId,
    this.contactName,
  });

  final String id;
  final String title;
  final String subtitle;
  final double amount;
  final bool isCredit;
  final TransactionType type;
  final TransactionStatus status;
  final DateTime timestamp;
  final String? reference;
  final String? merchantId;
  final String? contactName;
}
