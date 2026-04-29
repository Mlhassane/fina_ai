import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/isar_service.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../models/user_preference.dart';

final isarServiceProvider = Provider((ref) => IsarService());

final categoryStreamProvider = StreamProvider<List<CategoryItem>>((ref) {
  final db = ref.watch(isarServiceProvider);
  return db.listenToCategories();
});

final transactionStreamProvider = StreamProvider<List<TransactionItem>>((ref) {
  final db = ref.watch(isarServiceProvider);
  return db.listenToTransactions();
});

final accountProvider = FutureProvider<List<AccountItem>>((ref) {
  final db = ref.watch(isarServiceProvider);
  return db.getAllAccounts();
});

final userPrefsProvider = FutureProvider<UserPreference?>((ref) {
  final db = ref.watch(isarServiceProvider);
  return db.getUserPrefs();
});
