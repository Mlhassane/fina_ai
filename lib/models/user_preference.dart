import 'package:isar/isar.dart';

part 'user_preference.g.dart';

@collection
class UserPreference {
  Id id = Isar.autoIncrement;

  String? userName;
  String? userEmail;
  bool? isDarkMode;
  DateTime? lastBackup;
}
