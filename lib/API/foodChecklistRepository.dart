import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:vigo/Constants/apiConstants.dart';
import 'package:vigo/Dashboard/ViewModel/foodPermitReposiratory.dart';
import 'package:vigo/Database/DBManager.dart';
import 'package:vigo/Database/Storage/tokenStorage.dart';
import 'package:vigo/Inspections/Food/Model/foodChecklistModel.dart';

/// Downloads sections, sub-sections, items, food codes and purposes, then
/// saves them with DBManager. The form uses the saved copy, so it also works
/// without internet.
class FoodChecklistRepository {
  const FoodChecklistRepository();

  /// [onStep] gets the name of each part just before it is downloaded.
  Future<FoodChecklist> syncChecklist({
    void Function(String name)? onStep,
  }) async {
    final token = await TokenStorage.read();
    if (token == null) {
      throw const SyncException('Please log out and log in again.');
    }

    // One after the other, so the dashboard can show which one is running.
    Future<List<Map<String, dynamic>>> download(String name, String url) {
      onStep?.call(name);
      return _getList(url, token);
    }

    final replies = [
      await download('Sections', ApiConstants.foodSections),
      await download('Sub-sections', ApiConstants.foodSubSections),
      await download('Inspection items', ApiConstants.foodItems),
      await download('Food codes', ApiConstants.foodCodes),
      await download('Inspection purposes', ApiConstants.foodPurposes),
    ];

    final checklist = FoodChecklist(
      sections: replies[0].map(FoodSectionModel.fromMap).toList(),
      subSections: replies[1].map(FoodSubSectionModel.fromMap).toList(),
      items: replies[2].map(FoodItemModel.fromMap).toList(),
      codes: replies[3].map(FoodCodeModel.fromMap).toList(),
      purposes: replies[4].map(FoodPurposeModel.fromMap).toList(),
    );

    // Never replace a good saved checklist with an empty one.
    if (checklist.buildTree().isEmpty) {
      throw const SyncException('The server sent an empty food checklist.');
    }
    await DBManager.instance.saveFoodChecklist(checklist);
    return checklist;
  }

  Future<List<Map<String, dynamic>>> _getList(String url, String token) async {
    final response = await http.get(
      Uri.parse(url),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    ).timeout(ApiConstants.timeout);

    debugPrint('${Uri.parse(url).path} status: ${response.statusCode}');

    if (response.statusCode == 401) {
      throw const SyncException(
        'Your login has expired. Please log out and log in again.',
      );
    }
    if (response.statusCode != 200) {
      throw const SyncException('Could not download the food checklist.');
    }

    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic> ||
        json['status'] != true ||
        json['data'] is! List) {
      throw const SyncException('Unexpected reply from the server.');
    }
    return (json['data'] as List)
        .cast<Map<String, dynamic>>()
        .where(isActiveRow)
        .toList();
  }
}