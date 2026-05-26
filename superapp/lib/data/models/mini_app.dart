enum MiniAppType { native, webPlaceholder }

class MockMiniApp {
  const MockMiniApp({
    required this.id,
    required this.name,
    required this.nameAm,
    required this.description,
    required this.iconCodePoint,
    required this.colorValue,
    required this.type,
    required this.routePath,
    this.isRecent = false,
  });

  final String id;
  final String name;
  final String nameAm;
  final String description;
  final int iconCodePoint;
  final int colorValue;
  final MiniAppType type;
  final String routePath;
  final bool isRecent;
}
