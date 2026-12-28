import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Photos and signatures of the inspections.
///
/// The database keeps only the relative path, because iOS can change the
/// full path of the app's folder after an update.
abstract final class InspectionFiles {
  static String? _root;

  /// The app's documents folder.
  static Future<String> root() async =>
      _root ??= (await getApplicationDocumentsDirectory()).path;

  static String _folder(int inspectionId) =>
      p.join('food_inspections', '$inspectionId');

  static Future<String> _newPath(int inspectionId, String name) async {
    await Directory(p.join(await root(), _folder(inspectionId)))
        .create(recursive: true);
    // A new name each time, so an old picture is never shown from the cache.
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return p.join(
      _folder(inspectionId),
      '${p.basenameWithoutExtension(name)}_$stamp${p.extension(name)}',
    );
  }

  /// Copies a picked photo into the app and returns its relative path.
  static Future<String> savePhoto({
    required int inspectionId,
    required int itemId,
    required int slot,
    required String sourcePath,
  }) async {
    final extension = p.extension(sourcePath);
    final path = await _newPath(inspectionId, 'item${itemId}_$slot$extension');
    await File(sourcePath).copy(p.join(await root(), path));
    return path;
  }

  /// Saves a signature picture and returns its relative path.
  static Future<String> saveSignature({
    required int inspectionId,
    required String who,
    required Uint8List png,
  }) async {
    final path = await _newPath(inspectionId, 'sign_$who.png');
    await File(p.join(await root(), path)).writeAsBytes(png, flush: true);
    return path;
  }

  /// The file's content, or null when there is no file.
  static Future<Uint8List?> read(String path) async {
    if (path.isEmpty) return null;
    final file = File(p.join(await root(), path));
    return await file.exists() ? file.readAsBytes() : null;
  }

  static Future<bool> exists(String path) async =>
      path.isNotEmpty && await File(p.join(await root(), path)).exists();

  static Future<void> delete(String path) async {
    if (path.isEmpty) return;
    final file = File(p.join(await root(), path));
    if (await file.exists()) await file.delete();
  }

  /// Deletes every photo and signature of one inspection.
  static Future<void> deleteAll(int inspectionId) async {
    final folder = Directory(p.join(await root(), _folder(inspectionId)));
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}