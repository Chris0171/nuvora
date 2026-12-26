class Category {
  const Category({
    required this.id,
    required this.name,
    this.dataGeneration = 0,
  });

  final String id;
  final String name;
  final int dataGeneration;
}
