import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:vigo/Dashboard/Model/foodPermitModel.dart';
import 'package:vigo/Database/Storage/userModel.dart';
import 'package:vigo/Inspections/Food/Model/foodChecklistModel.dart';
import 'package:vigo/Inspections/Food/Model/foodInspectionModel.dart';


/// The only class that talks to the SQLite database.
/// Use it anywhere with DBManager.instance.
class DBManager {
  DBManager._();
  static final DBManager instance = DBManager._();

  static const _dbName = 'vigo.db';
  static const _dbVersion = 4;

  static const _userTable = 'users';
  static const _foodPermitTable = 'food_permits';

  // Checklist downloaded from the server
  static const _sectionTable = 'food_sections';
  static const _subSectionTable = 'food_sub_sections';
  static const _itemTable = 'food_items';
  static const _codeTable = 'food_codes';
  static const _purposeTable = 'food_purposes';

  // Inspections filled in on this device
  static const _inspectionTable = 'food_inspections';
  static const _answerTable = 'food_inspection_answers';
  static const _answerCodeTable = 'food_inspection_codes';
  static const _temperatureTable = 'food_inspection_temperatures';
  static const _sentTable = 'food_inspection_sent';

  Future<Database>? _database;

  /// Opens the database once, then reuses it.
  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Runs only the first time the app is opened on a device.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_userTable (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT NOT NULL,
        email_verified_at TEXT NOT NULL,
        is_active INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await _createFoodPermitTable(db);
    await _createFoodInspectionTables(db);
    await _addFoodSubmitTables(db);
  }

  /// Runs on devices that already have an older database.
  /// For each new table: raise _dbVersion by 1 and add one more "if" here.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _createFoodPermitTable(db);
    if (oldVersion < 3) await _createFoodInspectionTables(db);
    if (oldVersion < 4) await _addFoodSubmitTables(db);
  }

  Future<void> _createFoodPermitTable(Database db) async {
    await db.execute('''
      CREATE TABLE $_foodPermitTable (
        id INTEGER PRIMARY KEY,
        permit_number TEXT NOT NULL,
        fee_id INTEGER,
        is_catering_fee INTEGER NOT NULL,
        is_late_fee INTEGER NOT NULL,
        catering_fee TEXT NOT NULL,
        late_fee TEXT NOT NULL,
        permit_fee TEXT NOT NULL,
        total_fee TEXT NOT NULL,
        is_permit_fee_paid INTEGER NOT NULL,
        application_date TEXT NOT NULL,
        expiration_date TEXT NOT NULL,
        est_name TEXT NOT NULL,
        est_phone TEXT NOT NULL,
        est_address TEXT NOT NULL,
        est_city TEXT NOT NULL,
        est_state TEXT NOT NULL,
        est_zip TEXT NOT NULL,
        manager_name TEXT NOT NULL,
        manager_phone TEXT NOT NULL,
        manager_email TEXT NOT NULL,
        owner_id INTEGER,
        is_copy_est INTEGER NOT NULL,
        is_copy_owner INTEGER NOT NULL,
        applicant_name TEXT NOT NULL,
        applicant_address TEXT NOT NULL,
        applicant_city TEXT NOT NULL,
        applicant_state TEXT NOT NULL,
        applicant_zip TEXT NOT NULL,
        risk TEXT NOT NULL,
        renewed INTEGER NOT NULL,
        permit_status TEXT NOT NULL,
        active_date TEXT NOT NULL,
        previous_permit_status TEXT NOT NULL,
        previous_permit_id INTEGER,
        exp_permit_id INTEGER,
        created_by INTEGER,
        updated_by INTEGER,
        is_active INTEGER NOT NULL,
        is_import INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createFoodInspectionTables(Database db) async {
    // ---- Checklist from the server ----
    await db.execute('''
      CREATE TABLE $_sectionTable (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $_subSectionTable (
        id INTEGER PRIMARY KEY,
        new_food_section_id INTEGER NOT NULL,
        name TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $_itemTable (
        id INTEGER PRIMARY KEY,
        new_food_sub_section_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        is_in INTEGER NOT NULL,
        is_out INTEGER NOT NULL,
        is_na INTEGER NOT NULL,
        is_no INTEGER NOT NULL,
        is_cos INTEGER NOT NULL,
        is_r INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $_codeTable (
        id INTEGER PRIMARY KEY,
        item_id INTEGER NOT NULL,
        code TEXT NOT NULL,
        description TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $_purposeTable (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');

    // ---- Inspections filled in on this device ----
    await db.execute('''
      CREATE TABLE $_inspectionTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        permit_id INTEGER NOT NULL,
        permit_number TEXT NOT NULL,
        business_name TEXT NOT NULL,
        permit_holder TEXT NOT NULL,
        address TEXT NOT NULL,
        city TEXT NOT NULL,
        state TEXT NOT NULL,
        zip TEXT NOT NULL,
        phone TEXT NOT NULL,
        risk TEXT NOT NULL,
        person_in_charge TEXT NOT NULL,
        inspection_date TEXT NOT NULL,
        time_in TEXT NOT NULL,
        time_out TEXT NOT NULL,
        inspector_name TEXT NOT NULL,
        follow_up_date TEXT NOT NULL,
        purpose_id INTEGER NOT NULL,
        purpose_name TEXT NOT NULL,
        comments TEXT NOT NULL,
        pic_signature TEXT NOT NULL,
        pic_sign_date TEXT NOT NULL,
        pic_name TEXT NOT NULL,
        inspector_signature TEXT NOT NULL,
        inspector_sign_date TEXT NOT NULL,
        inspected_by TEXT NOT NULL,
        current_step INTEGER NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $_answerTable (
        inspection_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        result TEXT NOT NULL,
        cos INTEGER NOT NULL,
        repeat_violation INTEGER NOT NULL,
        photo1 TEXT NOT NULL,
        photo2 TEXT NOT NULL,
        PRIMARY KEY (inspection_id, item_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE $_answerCodeTable (
        inspection_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        slot INTEGER NOT NULL,
        food_code_id INTEGER NOT NULL,
        code TEXT NOT NULL,
        description TEXT NOT NULL,
        comment TEXT NOT NULL,
        PRIMARY KEY (inspection_id, item_id, slot)
      )
    ''');
    await db.execute('''
      CREATE TABLE $_temperatureTable (
        inspection_id INTEGER NOT NULL,
        slot INTEGER NOT NULL,
        location TEXT NOT NULL,
        temperature TEXT NOT NULL,
        PRIMARY KEY (inspection_id, slot)
      )
    ''');
  }

  /// Remembers what is already on the server, so a second Submit never sends
  /// the same thing twice.
  Future<void> _addFoodSubmitTables(Database db) async {
    await db.execute(
      'ALTER TABLE $_inspectionTable '
      'ADD COLUMN server_id INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute('''
      CREATE TABLE $_sentTable (
        inspection_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        PRIMARY KEY (inspection_id, item_id)
      )
    ''');
  }

  // ---------- User ----------

  /// Saves the logged-in user and removes any previous one.
  Future<void> saveUser(UserModel user) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_userTable);
      await txn.insert(_userTable, user.toMap());
    });
  }

  /// The logged-in user, or null if nobody is logged in.
  Future<UserModel?> getUser() async {
    final db = await database;
    final rows = await db.query(_userTable, limit: 1);
    return rows.isEmpty ? null : UserModel.fromMap(rows.first);
  }

  /// Used at logout. Also removes the downloaded permits, because they
  /// belong to the user who logged out. Unfinished inspections stay on the
  /// device and show again when the same user logs in.
  Future<void> deleteUser() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_foodPermitTable);
      await txn.delete(_userTable);
    });
  }

  // ---------- Food permits ----------

  /// Replaces all saved permits with the latest list from the server.
  /// If anything fails, the old permits are kept.
  Future<void> saveFoodPermits(List<FoodPermitModel> permits) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_foodPermitTable);
      final batch = txn.batch();
      for (final permit in permits) {
        batch.insert(
          _foodPermitTable,
          permit.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// All saved permits, sorted by business name.
  Future<List<FoodPermitModel>> getFoodPermits() async {
    final db = await database;
    final rows = await db.query(
      _foodPermitTable,
      orderBy: 'est_name COLLATE NOCASE',
    );
    return rows.map(FoodPermitModel.fromMap).toList();
  }

  Future<int> getFoodPermitCount() async {
    final db = await database;
    final rows =
        await db.rawQuery('SELECT COUNT(*) AS total FROM $_foodPermitTable');
    return rows.first['total'] as int;
  }

  // ---------- Food checklist ----------

  /// Replaces the saved checklist with the latest one from the server.
  Future<void> saveFoodChecklist(FoodChecklist checklist) async {
    final tables = <String, List<Map<String, Object?>>>{
      _sectionTable: [for (final row in checklist.sections) row.toMap()],
      _subSectionTable: [for (final row in checklist.subSections) row.toMap()],
      _itemTable: [for (final row in checklist.items) row.toMap()],
      _codeTable: [for (final row in checklist.codes) row.toMap()],
      _purposeTable: [for (final row in checklist.purposes) row.toMap()],
    };

    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      tables.forEach((table, rows) {
        batch.delete(table);
        for (final row in rows) {
          batch.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });
      await batch.commit(noResult: true);
    });
  }

  Future<FoodChecklist> getFoodChecklist() async {
    final db = await database;
    Future<List<Map<String, Object?>>> all(String table) =>
        db.query(table, orderBy: 'id');

    return FoodChecklist(
      sections:
          (await all(_sectionTable)).map(FoodSectionModel.fromMap).toList(),
      subSections: (await all(_subSectionTable))
          .map(FoodSubSectionModel.fromMap)
          .toList(),
      items: (await all(_itemTable)).map(FoodItemModel.fromMap).toList(),
      codes: (await all(_codeTable)).map(FoodCodeModel.fromMap).toList(),
      purposes:
          (await all(_purposeTable)).map(FoodPurposeModel.fromMap).toList(),
    );
  }

  // ---------- Food inspections ----------

  /// Saves an inspection with its answers and temperatures, and returns its
  /// id. An inspection with id 0 is added as a new one.
  Future<int> saveFoodInspection(
    FoodInspectionModel inspection,
    Map<int, FoodItemAnswer> answers,
    List<FoodTemperatureEntry> temperatures,
  ) async {
    final db = await database;
    return db.transaction((txn) async {
      final row = {
        ...inspection.toMap(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      var id = inspection.id;
      if (id == 0) {
        id = await txn.insert(_inspectionTable, row);
      } else {
        final updated = await txn.update(
          _inspectionTable,
          row,
          where: 'id = ?',
          whereArgs: [id],
        );
        if (updated == 0) return id; // It was deleted meanwhile.
      }

      final batch = txn.batch();
      for (final table in [_answerTable, _answerCodeTable, _temperatureTable]) {
        batch.delete(table, where: 'inspection_id = ?', whereArgs: [id]);
      }

      answers.forEach((itemId, answer) {
        if (answer.isEmpty) return;
        batch.insert(_answerTable, {
          'inspection_id': id,
          'item_id': itemId,
          'result': answer.result,
          'cos': answer.cos ? 1 : 0,
          'repeat_violation': answer.repeat ? 1 : 0,
          'photo1': answer.photos[0],
          'photo2': answer.photos[1],
        });
        for (var slot = 0; slot < answer.codes.length; slot++) {
          final entry = answer.codes[slot];
          if (entry.isEmpty) continue;
          batch.insert(_answerCodeTable, {
            'inspection_id': id,
            'item_id': itemId,
            'slot': slot,
            'food_code_id': entry.foodCodeId,
            'code': entry.code,
            'description': entry.description,
            'comment': entry.comment,
          });
        }
      });

      for (var slot = 0; slot < temperatures.length; slot++) {
        if (temperatures[slot].isEmpty) continue;
        batch.insert(_temperatureTable, {
          'inspection_id': id,
          'slot': slot,
          'location': temperatures[slot].location,
          'temperature': temperatures[slot].temperature,
        });
      }

      await batch.commit(noResult: true);
      return id;
    });
  }

  /// Inspections of one user, latest first.
  Future<List<FoodInspectionModel>> getFoodInspections(int userId) async {
    final db = await database;
    final rows = await db.query(
      _inspectionTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(FoodInspectionModel.fromMap).toList();
  }

  Future<FoodInspectionModel?> getFoodInspection(int id) async {
    final db = await database;
    final rows = await db.query(
      _inspectionTable,
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : FoodInspectionModel.fromMap(rows.first);
  }

  /// Item id > saved answer.
  Future<Map<int, FoodItemAnswer>> getFoodAnswers(int inspectionId) async {
    final db = await database;
    final answers = <int, FoodItemAnswer>{};

    final rows = await db.query(
      _answerTable,
      where: 'inspection_id = ?',
      whereArgs: [inspectionId],
    );
    for (final row in rows) {
      answers[row['item_id'] as int] = FoodItemAnswer(
        result: row['result'] as String,
        cos: row['cos'] == 1,
        repeat: row['repeat_violation'] == 1,
        photos: [row['photo1'] as String, row['photo2'] as String],
      );
    }

    final codeRows = await db.query(
      _answerCodeTable,
      where: 'inspection_id = ?',
      whereArgs: [inspectionId],
    );
    for (final row in codeRows) {
      final itemId = row['item_id'] as int;
      final answer = answers[itemId] ?? const FoodItemAnswer();
      answers[itemId] = answer.withCode(
        row['slot'] as int,
        FoodCodeEntry(
          foodCodeId: row['food_code_id'] as int,
          code: row['code'] as String,
          description: row['description'] as String,
          comment: row['comment'] as String,
        ),
      );
    }
    return answers;
  }

  Future<List<FoodTemperatureEntry>> getFoodTemperatures(
    int inspectionId,
  ) async {
    final db = await database;
    final rows = await db.query(
      _temperatureTable,
      where: 'inspection_id = ?',
      whereArgs: [inspectionId],
      orderBy: 'slot',
    );
    return [
      for (final (index, row) in rows.indexed)
        FoodTemperatureEntry(
          key: index,
          location: row['location'] as String,
          temperature: row['temperature'] as String,
        ),
    ];
  }

  /// Items of an inspection that are already on the server.
  Future<Set<int>> getFoodSentItems(int inspectionId) async {
    final db = await database;
    final rows = await db.query(
      _sentTable,
      where: 'inspection_id = ?',
      whereArgs: [inspectionId],
    );
    return {for (final row in rows) row['item_id'] as int};
  }

  /// [itemId] is an item, or foodTemperaturesSentId for the temperatures.
  Future<void> addFoodSentItem(int inspectionId, int itemId) async {
    final db = await database;
    await db.insert(
      _sentTable,
      {'inspection_id': inspectionId, 'item_id': itemId},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> deleteFoodInspection(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in [
        _answerTable,
        _answerCodeTable,
        _temperatureTable,
        _sentTable,
      ]) {
        await txn.delete(table, where: 'inspection_id = ?', whereArgs: [id]);
      }
      await txn.delete(_inspectionTable, where: 'id = ?', whereArgs: [id]);
    });
  }
}
