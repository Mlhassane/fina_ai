import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final userProvider = StateNotifierProvider<UserNotifier, String>((ref) {
  return UserNotifier();
});

class UserNotifier extends StateNotifier<String> {
  UserNotifier() : super("User") {
    loadName();
  }

  Future<void> loadName() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString('user_name') ?? "User";
  }

  Future<void> updateName(String newName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', newName);
    state = newName;
  }
}
