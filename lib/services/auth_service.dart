import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  static const String _sessionKey = 'farmai_current_user_v2';

  static const String _appId = String.fromEnvironment('BACK4APP_APP_ID');
  static const String _clientKey = String.fromEnvironment('BACK4APP_CLIENT_KEY');
  static const String _rawServerUrl = String.fromEnvironment(
    'BACK4APP_SERVER_URL',
    defaultValue: 'https://parseapi.back4app.com',
  );

  static String get _serverUrl {
    final trimmed = _rawServerUrl.trim().isEmpty
        ? 'https://parseapi.back4app.com'
        : _rawServerUrl.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static bool get isConfigured => _appId.isNotEmpty && _clientKey.isNotEmpty;

  static Map<String, String> _headers({String? sessionToken}) {
    final map = <String, String>{
      'X-Parse-Application-Id': _appId,
      'X-Parse-Client-Key': _clientKey,
      'Content-Type': 'application/json',
      'X-Parse-Revocable-Session': '1',
    };
    if (sessionToken != null && sessionToken.isNotEmpty) {
      map['X-Parse-Session-Token'] = sessionToken;
    }
    return map;
  }

  static Future<FarmUser?> loadSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final user = FarmUser.fromJson(decoded);
      if (user.objectId.isEmpty || user.sessionToken.isEmpty) return null;
      return user;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveUser(FarmUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  /// Sign Up with Name, Email, Country, Profile Picture (base64), and Password.
  static Future<FarmUser> signUp({
    required String name,
    required String email,
    required String country,
    required String password,
    String profileImageBase64 = '',
  }) async {
    _ensureConfigured();
    final uri = Uri.parse('$_serverUrl/users');

    try {
      final response = await http
          .post(
            uri,
            headers: _headers(),
            body: jsonEncode({
              'username': name.trim(),
              'email': email.trim(),
              'password': password,
              'country': country.trim(),
              'profilePicBase64': profileImageBase64,
            }),
          )
          .timeout(const Duration(seconds: 25));

      final data = _tryDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final user = FarmUser(
          objectId: (data?['objectId'] as String?) ?? '',
          name: name.trim(),
          email: email.trim(),
          country: country.trim(),
          sessionToken: (data?['sessionToken'] as String?) ?? '',
          profileImageBase64: profileImageBase64,
        );
        await _saveUser(user);
        return user;
      }

      throw AuthException(_extractError(data, response.statusCode));
    } on TimeoutException {
      throw const AuthException('Connection timed out. Please try again.');
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Network error: $e');
    }
  }

  /// Login using ONLY Name (username) and Password.
  static Future<FarmUser> login({
    required String name,
    required String password,
  }) async {
    _ensureConfigured();
    final uri = Uri.parse('$_serverUrl/login').replace(
      queryParameters: {
        'username': name.trim(),
        'password': password,
      },
    );

    try {
      final response = await http
          .get(uri, headers: _headers())
          .timeout(const Duration(seconds: 25));

      final data = _tryDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final user = FarmUser.fromJson(data ?? {});
        if (user.objectId.isEmpty || user.sessionToken.isEmpty) {
          throw const AuthException('Invalid login response from server.');
        }
        await _saveUser(user);
        return user;
      }

      throw AuthException(_extractError(data, response.statusCode));
    } on TimeoutException {
      throw const AuthException('Connection timed out. Please try again.');
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Network error: $e');
    }
  }

  /// Update any profile field (Name, Email, Country, Profile Picture, or Password).
  static Future<FarmUser> updateProfile({
    required FarmUser currentUser,
    required String newName,
    required String newEmail,
    required String newCountry,
    required String newProfileImageBase64,
    String? newPassword,
  }) async {
    _ensureConfigured();
    final uri = Uri.parse('$_serverUrl/users/${currentUser.objectId}');

    final payload = <String, dynamic>{
      'username': newName.trim(),
      'email': newEmail.trim(),
      'country': newCountry.trim(),
      'profilePicBase64': newProfileImageBase64,
    };
    if (newPassword != null && newPassword.trim().isNotEmpty) {
      payload['password'] = newPassword.trim();
    }

    try {
      final response = await http
          .put(
            uri,
            headers: _headers(sessionToken: currentUser.sessionToken),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 25));

      final data = _tryDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final updated = currentUser.copyWith(
          name: newName.trim(),
          email: newEmail.trim(),
          country: newCountry.trim(),
          profileImageBase64: newProfileImageBase64,
        );
        await _saveUser(updated);
        return updated;
      }

      throw AuthException(_extractError(data, response.statusCode));
    } on TimeoutException {
      throw const AuthException('Connection timed out. Please try again.');
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Network error: $e');
    }
  }

  /// Permanently delete user account from Back4App and wipe local saved history.
  static Future<void> deleteAccount(FarmUser user) async {
    _ensureConfigured();
    final uri = Uri.parse('$_serverUrl/users/${user.objectId}');

    try {
      final response = await http
          .delete(
            uri,
            headers: _headers(sessionToken: user.sessionToken),
          )
          .timeout(const Duration(seconds: 25));

      final data = _tryDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_sessionKey);
        await prefs.remove('farmai_egg_batches_${user.objectId}');
        await prefs.remove('farmai_chat_${user.objectId}');
        return;
      }

      throw AuthException(_extractError(data, response.statusCode));
    } on TimeoutException {
      throw const AuthException('Connection timed out. Please try again.');
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Network error: $e');
    }
  }

  static void _ensureConfigured() {
    if (!isConfigured) {
      throw const AuthException(
        'Back4App secrets missing. Please configure GitHub Actions Secrets.',
      );
    }
  }

  static String _extractError(Map<String, dynamic>? data, int statusCode) {
    final msg = data?['error']?.toString();
    if (msg != null && msg.isNotEmpty) return msg;
    return 'Request failed ($statusCode).';
  }

  static Map<String, dynamic>? _tryDecode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }
}
