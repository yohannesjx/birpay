class MockProduct {
  const MockProduct({
    required this.id,
    required this.name,
    required this.nameAm,
    required this.description,
    required this.price,
    required this.merchantName,
    required this.category,
    required this.iconCodePoint,
    required this.colorValue,
  });

  final String id;
  final String name;
  final String nameAm;
  final String description;
  final double price;
  final String merchantName;
  final String category;
  final int iconCodePoint;
  final int colorValue;
}
