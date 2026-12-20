/// Blueprints for the default expense categories seeded per new user.
class DefaultCategorySeed {
  const DefaultCategorySeed({
    required this.id,
    required this.name,
    required this.icon,
  });

  final String id;
  final String name;
  final String icon;
}

const List<DefaultCategorySeed> kDefaultCategories = [
  DefaultCategorySeed(id: 'default_food', name: 'Food', icon: 'restaurant'),
  DefaultCategorySeed(
    id: 'default_travel',
    name: 'Travel',
    icon: 'directions_car',
  ),
  DefaultCategorySeed(
    id: 'default_shopping',
    name: 'Shopping',
    icon: 'shopping_bag',
  ),
  DefaultCategorySeed(id: 'default_education', name: 'Education', icon: 'school'),
  DefaultCategorySeed(id: 'default_cosmetics', name: 'Cosmetics', icon: 'spa'),
  DefaultCategorySeed(id: 'default_bills', name: 'Bills', icon: 'receipt_long'),
  DefaultCategorySeed(
    id: 'default_medical',
    name: 'Medical',
    icon: 'local_hospital',
  ),
  DefaultCategorySeed(id: 'default_other', name: 'Other', icon: 'category'),
];
