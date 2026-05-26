class MockPromotion {
  const MockPromotion({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.gradientStart,
    required this.gradientEnd,
    required this.iconCodePoint,
  });

  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final int gradientStart;
  final int gradientEnd;
  final int iconCodePoint;
}
