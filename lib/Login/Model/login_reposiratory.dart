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

    final token = result.token;
    final user = result.user;
    if (token == null || user == null) {
      debugPrint('Login API: token or user missing. '
          'Keys: ${json.keys.toList()}');
      throw const LoginException('Unexpected reply from the server.');
    }

    try {
      await DBManager.instance.saveUser(user);
      await TokenStorage.save(token);
    } catch (e, stackTrace) {
      debugPrint('Saving the login failed: $e\n$stackTrace');
      throw const LoginException('Could not save your login on this device.');
    }

    return result;
  }

  /// Removes the saved user and token from this device.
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