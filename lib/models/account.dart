import 'package:isar/isar.dart';

part 'account.g.dart';

@collection
class AccountItem {
  Id id = Isar.autoIncrement;

  late String name;

  late double balance;

  late int colorValue;
}
