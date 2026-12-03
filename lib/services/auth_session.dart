import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/user_model.dart';

/// Menyimpan status autentikasi (Bearer Token dan User)
/// secara persisten menggunakan SharedPreferences.
class AuthSession extends ChangeNotifier {
  static const _keyToken = 'auth_token';
  static const _keyUser = 'auth_user';

  String? _token;
  UserModel? _user;
  final String _baseUrl = ApiConfig.defaultBaseUrl;
  bool _initialized = false;

  String? get token => _token;
  UserModel? get user => _user;
  String get baseUrl => _baseUrl;
  bool get isInitialized => _initialized;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_keyToken);
    final userRaw = prefs.getString(_keyUser);
    if (userRaw != null && userRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(userRaw);
        if (decoded is Map<String, dynamic>) {
          _user = UserModel.fromJson(decoded);
        }
      } catch (_) {
        _user = null;
      }
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> saveSession({
    required String token,
    required UserModel user,
  }) async {
    _token = token;
    _user = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, token);
    await prefs.setString(_keyUser, jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> clearSession() async {
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUser);
    notifyListeners();
  }
}
