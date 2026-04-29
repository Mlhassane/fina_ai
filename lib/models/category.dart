import 'package:isar/isar.dart';

part 'category.g.dart';

@collection
class CategoryItem {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String name;

  late String iconIdentifier;

  late int colorValue;
  
  double? budgetLimit;

  CategoryItem copyWith({
    String? name,
    String? iconIdentifier,
    int? colorValue,
    double? budgetLimit,
  }) {
    return CategoryItem()
      ..id = id
      ..name = name ?? this.name
      ..iconIdentifier = iconIdentifier ?? this.iconIdentifier
      ..colorValue = colorValue ?? this.colorValue
      ..budgetLimit = budgetLimit ?? this.budgetLimit;
  }
}
