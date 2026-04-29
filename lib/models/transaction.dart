import 'package:isar/isar.dart';
import 'category.dart';
import 'account.dart';

part 'transaction.g.dart';

@collection
class TransactionItem {
  Id id = Isar.autoIncrement;

  late String title;
  
  late double amount;
  
  late DateTime date;

  late bool isIncome;
  
  String? iconIdentifier;

  final category = IsarLink<CategoryItem>();
  
  final account = IsarLink<AccountItem>();
}
