import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:vigo/Constants/apiConstants.dart';
import 'package:vigo/Database/DBManager.dart';
import 'package:vigo/Database/Storage/tokenStorage.dart';
import 'package:vigo/Login/Model/loginResponse.dart';

/// Throw this to show [message] to the user on the login screen.
class LoginException implements Exception {
  const LoginException(this.message);
  final String message;
}

/// Talks to your server. It knows nothing about the UI or the bloc.
class LoginRepository {
  const LoginRepository();

  Future<LoginResponse> login(String email, String password) async {
    // The password goes in the body, never in the URL.
    final response = await http
        .post(
          Uri.parse(ApiConstants.login),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(ApiConstants.timeout);

    // Safe to log: contains no password or token.
    debugPrint('Login API status: ${response.statusCode}');

    if (response.statusCode >= 500) {
      throw const LoginException('Server problem. Please try again later.');
    }

    final json = _decode(response.body);
    final result = LoginResponse.fromJson(json);
    final isOk = response.statusCode >= 200 && response.statusCode < 300;

    if (!isOk || !result.success) {
      throw LoginException(result.message ?? 'Incorrect email or password.');
    }

    // Never let the user in unless the server really sent a token.
    final token = result.token;
    final user = result.user;
    if (token == null || user == null) {
      debugPrint('Login API: no token or user found. Keys: ${json.keys.toList()}');
      throw const LoginException('Unexpected reply from the server.');
    }

    // Auto login and all other APIs use this saved user and token.
    try {
      await DBManager.instance.saveUser(user);
      await TokenStorage.save(token);
    } catch (e) {
      debugPrint('Save login error: $e');
      throw const LoginException('Could not save your login on this device.');
    }

    return result;
  }

  /// For auto login: true when both the token and the user are saved.
  Future<bool> isLoggedIn() async {
    try {
      final token = await TokenStorage.read();
      if (token == null || token.isEmpty) return false;
      // iOS keeps the token even after the app is deleted, but not the user.
      return await DBManager.instance.getUser() != null;
    } catch (e) {
      debugPrint('Auto login error: $e');
      return false; // Show the login screen.
    }
  }

  /// Removes the saved token, user and permits from this device.
  Future<void> logout() async {
    await TokenStorage.delete();
    await DBManager.instance.deleteUser();
  }

  Map<String, dynamic> _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      debugPrint('Login API: the reply was not JSON.');
    }
    throw const LoginException('Unexpected reply from the server.');
  }
}