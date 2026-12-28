import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:vigo/Constants/apiConstants.dart';
import 'package:vigo/Dashboard/Model/foodPermitModel.dart';
import 'package:vigo/Database/DBManager.dart';

import '../../Database/Storage/tokenStorage.dart';


/// Throw this to show [message] to the user on the dashboard.
class SyncException implements Exception {
  const SyncException(this.message);
  final String message;
}

/// Downloads the food permits and saves them with DBManager.
class FoodPermitRepository {
  const FoodPermitRepository();

  Future<void> syncPermits() async {
    final token = await TokenStorage.read();
    if (token == null) {
      throw const SyncException('Please log out and log in again.');
    }

    final response = await http.get(
      Uri.parse(ApiConstants.foodPermitList),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    ).timeout(ApiConstants.timeout);

    // Never print the token or the permits: they contain private details.
    debugPrint('Food permit API status: ${response.statusCode}');

    if (response.statusCode == 401) {
      throw const SyncException(
        'Your login has expired. Please log out and log in again.',
      );
    }
    if (response.statusCode != 200) {
      throw const SyncException('Could not download the food permits.');
    }

    // A reply that isn't valid throws here, so the saved permits stay safe.
    await DBManager.instance.saveFoodPermits(_parse(response.body));
  }

  List<FoodPermitModel> _parse(String body) {
    final json = jsonDecode(body);
    if (json is! Map<String, dynamic> ||
        json['status'] != true ||
        json['data'] is! List) {
      throw const SyncException('Unexpected reply from the server.');
    }
    return (json['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(FoodPermitModel.fromMap)
        .toList();
  }
}