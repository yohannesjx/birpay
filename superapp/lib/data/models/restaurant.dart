class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.nameAm,
    required this.description,
    required this.price,
    required this.category,
  });

  final String id;
  final String name;
  final String nameAm;
  final String description;
  final double price;
  final String category;
}

class MockRestaurant {
  const MockRestaurant({
    required this.id,
    required this.name,
    required this.nameAm,
    required this.cuisine,
    required this.rating,
    required this.deliveryMinutes,
    required this.city,
    required this.menu,
    required this.iconCodePoint,
    required this.colorValue,
  });

  final String id;
  final String name;
  final String nameAm;
  final String cuisine;
  final double rating;
  final int deliveryMinutes;
  final String city;
  final List<MenuItem> menu;
  final int iconCodePoint;
  final int colorValue;
}
