class MockMerchant {
  const MockMerchant({
    required this.id,
    required this.name,
    required this.nameAm,
    required this.category,
    required this.distanceKm,
    required this.rating,
    required this.city,
    required this.address,
    required this.iconCodePoint,
    required this.colorValue,
    this.cashbackPercent,
  });

  final String id;
  final String name;
  final String nameAm;
  final String category;
  final double distanceKm;
  final double rating;
  final String city;
  final String address;
  final int iconCodePoint;
  final int colorValue;
  final double? cashbackPercent;
}
