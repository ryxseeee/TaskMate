import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';

class LocalStorageService {
  static const String _themeKey = 'app_theme_mode';
  static const String _cachedTasksKey = 'cached_tasks_';
  static const String _cachedUserKey = 'cached_user_profile';
  static const String _accountsKey = 'registered_accounts_map';

  static Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode);
  }

  static Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey) ?? 'light';
  }

  static Future<void> cacheUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cachedUserKey, jsonEncode(user.toMap()));
  }

  static Future<UserModel?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_cachedUserKey);
    if (data == null) return null;
    try {
      final map = jsonDecode(data) as Map<String, dynamic>;
      return UserModel.fromMap(map);
    } catch (_) {
      return null;
    }
  }

  // --- Local Accounts Storage (for offline / unconfigured demo mode) ---
  static Future<void> saveLocalAccount({
    required String email,
    required String password,
    required UserModel user,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    Map<String, dynamic> accounts = {};
    if (raw != null) {
      try {
        accounts = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {}
    }

    accounts[email.toLowerCase()] = {
      'password': password,
      'user': user.toMap(),
    };

    await prefs.setString(_accountsKey, jsonEncode(accounts));
    await cacheUser(user);
  }

  static Future<Map<String, dynamic>?> getLocalAccount(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null) return null;
    try {
      final accounts = jsonDecode(raw) as Map<String, dynamic>;
      return accounts[email.toLowerCase()] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  // --- Tasks Cache & Local Database ---
  static Future<void> cacheTasks(String userId, List<TaskModel> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final list = tasks.map((t) => t.toMap()).toList();
    await prefs.setString('$_cachedTasksKey$userId', jsonEncode(list));
  }

  static Future<List<TaskModel>> getCachedTasks(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('$_cachedTasksKey$userId');
    if (data == null) return [];
    try {
      final List decoded = jsonDecode(data) as List;
      return decoded
          .map((m) => TaskModel.fromMap(Map<String, dynamic>.from(m as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachedUserKey);
  }
}
