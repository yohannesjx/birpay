class MockUtilityProvider {
  const MockUtilityProvider({
    required this.id,
    required this.name,
    required this.nameAm,
    required this.category,
    required this.iconCodePoint,
    required this.colorValue,
    required this.sampleAccountHint,
  });

  final String id;
  final String name;
  final String nameAm;
  final String category;
  final int iconCodePoint;
  final int colorValue;
  final String sampleAccountHint;
}
