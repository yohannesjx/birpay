class MockBankCard {
  const MockBankCard({
    required this.id,
    required this.bankName,
    required this.lastFour,
    required this.cardType,
    required this.isDefault,
    required this.colorValue,
  });

  final String id;
  final String bankName;
  final String lastFour;
  final String cardType;
  final bool isDefault;
  final int colorValue;
}
