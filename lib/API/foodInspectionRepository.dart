import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'package:vigo/Constants/apiConstants.dart';
import 'package:vigo/Dashboard/ViewModel/foodPermitReposiratory.dart';
import 'package:vigo/Database/Storage/tokenStorage.dart';
import 'package:vigo/Inspections/Food/Model/foodFormat.dart';
import 'package:vigo/Inspections/Food/Model/foodInspectionModel.dart';
import 'package:vigo/Storage/inspectionFiles.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
/// Sends a finished inspection to the server with three APIs.
class FoodInspectionRepository {
  const FoodInspectionRepository();

  // ---------------- Request bodies ----------------

  /// Body of Submit 1.
  Future<Map<String, Object?>> _inspectionBody(FoodInspectionModel i) async {
    return {
      'permitId': i.permitId,
      'inspection_date': FoodFormat.date(i.inspectionDate),
      'inspector_id': i.userId,
      'purpose_id': i.purposeId,
      'time_in': FoodFormat.time(i.timeIn),
      'person_in_charge': i.personInCharge.trim(),
      'generalComment': i.comments.trim(),
      'receivedBy': i.picName.trim(),
      'inspectedBy': i.inspectedBy,
      'time_out': FoodFormat.time(i.timeOut),
      'receivedSignature': await _base64(i.picSignature),
      'receivedSignatureDate': FoodFormat.date(i.picSignDate),
      'inspectedSignature': await _base64(i.inspectorSignature),
      'inspectedSignatureDate': FoodFormat.date(i.inspectorSignDate),
      'followUp': FoodFormat.date(i.followUpDate),
    };
  }

  /// Body of Submit 2, for one item.
  Future<Map<String, Object?>> _itemBody(
    int serverId,
    int itemId,
    String itemName,
    FoodItemAnswer answer,
  ) async {
    String mark(String name) => answer.isOn(name) ? name : '';

    return {
      'inspectionId': serverId,
      'itemId': itemId,
      'out': mark('OUT'),
      'in': mark('IN'),
      'na': mark('NA'),
      'no': mark('NO'),
      'cos': mark('COS'),
      'r': mark('R'),
      'description': itemName,
      // The items API has no points yet.
      'point': 0,
      'image': await _photoBase64(answer.photos[0]),
      'image2': await _photoBase64(answer.photos[1]),
      'code_details': [
        for (final entry in answer.codes)
          if (entry.foodCodeId != 0)
            {
              'code': entry.foodCodeId,
              'description': entry.description,
              'comment': entry.comment.trim(),
            },
      ],
    };
  }

  /// Body of Submit 3.
  List<Map<String, Object?>> _temperaturesBody(
    int serverId,
    List<FoodTemperatureEntry> rows,
  ) {
    return [
      for (final row in rows)
        {
          'inspectionId': serverId,
          'locations': row.location.trim(),
          'temps': int.tryParse(row.temperature.trim()),
        },
    ];
  }

  /// All request bodies as text, to check them before Submit.
  Future<String> previewBodies({
    required FoodInspectionModel inspection,
    required Map<int, String> itemNames,
    required Map<int, FoodItemAnswer> answers,
    required List<FoodTemperatureEntry> temperatures,
  }) async {
    final serverId = inspection.serverId;
    final text = StringBuffer()
      ..writeln('SUBMIT 1: ${ApiConstants.foodInspection}')
      ..writeln(_pretty(await _inspectionBody(inspection)));

    final itemIds = [
      for (final entry in answers.entries)
        if (!entry.value.isEmpty) entry.key,
    ]..sort();
    for (final id in itemIds) {
      final body =
          await _itemBody(serverId, id, itemNames[id] ?? '', answers[id]!);
      text
        ..writeln('\nSUBMIT 2: ${ApiConstants.foodInspectionDetails}')
        ..writeln(_pretty(body));
    }

    final rows = temperatures.where((row) => !row.isEmpty).toList();
    if (rows.isNotEmpty) {
      text
        ..writeln('\nSUBMIT 3: ${ApiConstants.foodInspectionTemperatures}')
        ..writeln(_pretty(_temperaturesBody(serverId, rows)));
    }
    return text.toString();
  }

  static String _pretty(Object? body) =>
      const JsonEncoder.withIndent('  ').convert(_shorten(body, ''));

  /// Photos and signatures are very long, so only their size is shown.
  static Object? _shorten(Object? value, String key) {
    const images = {'receivedSignature', 'inspectedSignature', 'image', 'image2'};
    if (value is Map) {
      return {
        for (final entry in value.entries)
          '${entry.key}': _shorten(entry.value, '${entry.key}'),
      };
    }
    if (value is List) return [for (final row in value) _shorten(row, '')];
    if (value is String && value.isNotEmpty && images.contains(key)) {
      return '<base64, ${value.length} characters>';
    }
    return value;
  }

  // ---------------- Submit ----------------

  /// Submit 1: creates the inspection. Gives the server's inspectionId, which
  /// Submit 2 and Submit 3 need.
  Future<int> submitInspection(FoodInspectionModel inspection) async {
    final reply = await _post(
      ApiConstants.foodInspection,
      await _inspectionBody(inspection),
    );

    final id = int.tryParse('${reply['inspectionId']}') ?? 0;
    if (id == 0) {
      throw const SyncException('The server did not send an inspection id.');
    }
    return id;
  }

  /// Submit 2: one item with its food codes and photos.
  Future<void> submitItem({
    required int serverId,
    required int itemId,
    required String itemName,
    required FoodItemAnswer answer,
  }) async {
    await _post(
      ApiConstants.foodInspectionDetails,
      await _itemBody(serverId, itemId, itemName, answer),
    );
  }

  /// Submit 3: all temperatures together.
  Future<void> submitTemperatures(
    int serverId,
    List<FoodTemperatureEntry> rows,
  ) async {
    await _post(
      ApiConstants.foodInspectionTemperatures,
      _temperaturesBody(serverId, rows),
    );
  }

  Future<String> _base64(String path) async {
    final bytes = await InspectionFiles.read(path);
    return bytes == null ? '' : base64Encode(bytes);
  }

  /// Makes a photo smaller before sending. Camera photos are big, and servers
  /// refuse requests over their size limit. The saved photo is not changed.
  Future<String> _photoBase64(String path) async {
    if (path.isEmpty) return '';
    try {
      final small = await FlutterImageCompress.compressWithFile(
        p.join(await InspectionFiles.root(), path),
        minWidth: 800,
        minHeight: 800,
        quality: 50,
      );
      if (small != null && small.isNotEmpty) return base64Encode(small);
    } catch (e) {
      debugPrint('Photo compress error: $e');
    }
    return _base64(path); // Send the original instead.
  }

  Future<Map<String, dynamic>> _post(String url, Object body) async {
    final token = await TokenStorage.read();
    if (token == null) {
      throw const SyncException('Please log out and log in again.');
    }

    // Only while developing: the body contains names, so a released app must
    // never print it. The token is never printed.
    if (kDebugMode) debugPrint('POST $url\n${_pretty(body)}');

    final jsonText = jsonEncode(body);
    debugPrint('Request size: ${jsonText.length ~/ 1024} KB');

    final response = await http
        .post(
          Uri.parse(url),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonText,
        )
        .timeout(ApiConstants.submitTimeout);

    debugPrint('${Uri.parse(url).path} status: ${response.statusCode}');

    if (response.statusCode == 401) {
      throw const SyncException(
        'Your login has expired. Please log out and log in again.',
      );
    }

    if (response.statusCode == 413) {
      throw const SyncException('The photos are too big for the server (413).');
    }

    Object? json;
    try {
      json = jsonDecode(response.body);
    } on FormatException {
      json = null; // For example an HTML error page.
    }
    final reply = json is Map<String, dynamic> ? json : <String, dynamic>{};

    final success = response.statusCode >= 200 && response.statusCode < 300;
    if (!success || reply['status'] != true) {
      if (kDebugMode) {
        final text = response.body;
        debugPrint('Server reply: '
            '${text.length > 1000 ? text.substring(0, 1000) : text}');
      }
      final message = reply['message']?.toString() ?? '';
      throw SyncException(
        message.isEmpty
            ? 'The server returned an error (${response.statusCode}).'
            : 'Server: $message',
      );
    }
    return reply;
  }
}