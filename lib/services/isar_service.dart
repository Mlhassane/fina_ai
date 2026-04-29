import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../models/user_preference.dart';

class IsarService {
  late Future<Isar> db;

  IsarService() {
    db = openDB();
  }

  Future<Isar> openDB() async {
    if (Isar.instanceNames.isEmpty) {
      final dir = await getApplicationDocumentsDirectory();
      return await Isar.open(
        [TransactionItemSchema, CategoryItemSchema, AccountItemSchema, UserPreferenceSchema],
        directory: dir.path,
        inspector: true,
      );
    }
    return Future.value(Isar.getInstance());
  }

  // Transactions
  Future<void> saveTransaction(TransactionItem newTransaction) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.transactionItems.put(newTransaction);
      await newTransaction.category.save();
      await newTransaction.account.save();
    });
  }

  Stream<List<TransactionItem>> listenToTransactions() async* {
    final isar = await db;
    yield* isar.transactionItems.where().sortByDateDesc().watch(fireImmediately: true);
  }

  Future<List<TransactionItem>> getAllTransactions() async {
    final isar = await db;
    return await isar.transactionItems.where().sortByDateDesc().findAll();
  }

  Future<void> deleteTransaction(Id id) async {
    final isar = await db;
    await isar.writeTxn(() => isar.transactionItems.delete(id));
  }

  // Categories
  Future<void> saveCategory(CategoryItem category) async {
    final isar = await db;
    isar.writeTxnSync<int>(() => isar.categoryItems.putSync(category));
  }
  
  Future<List<CategoryItem>> getAllCategories() async {
    final isar = await db;
    return await isar.categoryItems.where().findAll();
  }

  Future<void> updateCategory(CategoryItem category) async {
    final isar = await db;
    await isar.writeTxn(() => isar.categoryItems.put(category));
  }

  Stream<List<CategoryItem>> listenToCategories() async* {
    final isar = await db;
    yield* isar.categoryItems.where().watch(fireImmediately: true);
  }

  // Accounts
  Future<void> saveAccount(AccountItem account) async {
    final isar = await db;
    isar.writeTxnSync<int>(() => isar.accountItems.putSync(account));
  }

  Future<void> updateAccount(AccountItem account) async {
    final isar = await db;
    await isar.writeTxn(() => isar.accountItems.put(account));
  }
  
  Future<List<AccountItem>> getAllAccounts() async {
    final isar = await db;
    return await isar.accountItems.where().findAll();
  }

  // User Preferences
  Future<UserPreference?> getUserPrefs() async {
    final isar = await db;
    final prefs = await isar.userPreferences.where().findFirst();
    if (prefs == null) {
      final initial = UserPreference()
        ..userName = "User Name"
        ..userEmail = "user@example.com";
      await isar.writeTxn(() => isar.userPreferences.put(initial));
      return initial;
    }
    return prefs;
  }

  Future<void> saveUserPrefs(UserPreference prefs) async {
    final isar = await db;
    await isar.writeTxn(() => isar.userPreferences.put(prefs));
  }
}
