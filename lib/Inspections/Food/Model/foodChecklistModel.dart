// The checklist downloaded from the server: sections, sub-sections, items,
// food codes and purposes. The keys are the same in the API and the database.

int _int(Object? value) =>
    value is int ? value : int.tryParse('${value ?? ''}') ?? 0;

bool _flag(Object? value) => value == true || _int(value) == 1;

String _text(Object? value) => value?.toString().trim() ?? '';

/// False for rows that were switched off or deleted on the server.
bool isActiveRow(Map<String, dynamic> map) =>
    (!map.containsKey('status') || _flag(map['status'])) &&
    _text(map['deleted_at']).isEmpty;

class FoodSectionModel {
  const FoodSectionModel({required this.id, required this.name});

  final int id;
  final String name;

  factory FoodSectionModel.fromMap(Map<String, dynamic> map) =>
      FoodSectionModel(id: _int(map['id']), name: _text(map['name']));

  Map<String, Object?> toMap() => {'id': id, 'name': name};
}

class FoodSubSectionModel {
  const FoodSubSectionModel({
    required this.id,
    required this.sectionId,
    required this.name,
  });

  final int id;
  final int sectionId;
  final String name;

  factory FoodSubSectionModel.fromMap(Map<String, dynamic> map) =>
      FoodSubSectionModel(
        id: _int(map['id']),
        sectionId: _int(map['new_food_section_id']),
        name: _text(map['name']),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'new_food_section_id': sectionId,
        'name': name,
      };
}

/// One question. The is_... flags say which buttons it shows.
class FoodItemModel {
  const FoodItemModel({
    required this.id,
    required this.subSectionId,
    required this.name,
    required this.isIn,
    required this.isOut,
    required this.isNa,
    required this.isNo,
    required this.isCos,
    required this.isR,
  });

  /// Also the item number on the form and on the PDF (1 to 56).
  final int id;
  final int subSectionId;
  final String name;
  final bool isIn;
  final bool isOut;
  final bool isNa;
  final bool isNo;
  final bool isCos;
  final bool isR;

  /// Buttons of this item, in the same order as the PDF columns.
  List<String> get buttons => [
        if (isIn) 'IN',
        if (isOut) 'OUT',
        if (isNa) 'NA',
        if (isNo) 'NO',
        if (isCos) 'COS',
        if (isR) 'R',
      ];

  factory FoodItemModel.fromMap(Map<String, dynamic> map) => FoodItemModel(
        id: _int(map['id']),
        subSectionId: _int(map['new_food_sub_section_id']),
        name: _text(map['name']),
        isIn: _flag(map['is_in']),
        isOut: _flag(map['is_out']),
        isNa: _flag(map['is_na']),
        isNo: _flag(map['is_no']),
        isCos: _flag(map['is_cos']),
        isR: _flag(map['is_r']),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'new_food_sub_section_id': subSectionId,
        'name': name,
        'is_in': isIn ? 1 : 0,
        'is_out': isOut ? 1 : 0,
        'is_na': isNa ? 1 : 0,
        'is_no': isNo ? 1 : 0,
        'is_cos': isCos ? 1 : 0,
        'is_r': isR ? 1 : 0,
      };
}

class FoodCodeModel {
  const FoodCodeModel({
    required this.id,
    required this.itemId,
    required this.code,
    required this.description,
  });

  final int id;
  final int itemId;
  final String code;
  final String description;

  factory FoodCodeModel.fromMap(Map<String, dynamic> map) => FoodCodeModel(
        id: _int(map['id']),
        itemId: _int(map['item_id']),
        code: _text(map['code']),
        description: _text(map['description']),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'item_id': itemId,
        'code': code,
        'description': description,
      };
}

class FoodPurposeModel {
  const FoodPurposeModel({required this.id, required this.name});

  final int id;
  final String name;

  factory FoodPurposeModel.fromMap(Map<String, dynamic> map) =>
      FoodPurposeModel(id: _int(map['id']), name: _text(map['name']));

  Map<String, Object?> toMap() => {'id': id, 'name': name};
}

/// A sub-section with its items, ready to show.
class FoodPartNode {
  const FoodPartNode({required this.part, required this.items});

  final FoodSubSectionModel part;
  final List<FoodItemModel> items;
}

/// A section with its sub-sections, ready to show.
class FoodSectionNode {
  const FoodSectionNode({required this.section, required this.parts});

  final FoodSectionModel section;
  final List<FoodPartNode> parts;

  Iterable<FoodItemModel> get items => parts.expand((part) => part.items);
}

/// Everything the five checklist APIs return.
class FoodChecklist {
  const FoodChecklist({
    this.sections = const [],
    this.subSections = const [],
    this.items = const [],
    this.codes = const [],
    this.purposes = const [],
  });

  final List<FoodSectionModel> sections;
  final List<FoodSubSectionModel> subSections;
  final List<FoodItemModel> items;
  final List<FoodCodeModel> codes;
  final List<FoodPurposeModel> purposes;

  bool get isEmpty => items.isEmpty;

  /// Section > sub-section > items. Sections without items are left out.
  List<FoodSectionNode> buildTree() {
    final tree = <FoodSectionNode>[];
    for (final section in sections) {
      final parts = <FoodPartNode>[];
      for (final part in subSections) {
        if (part.sectionId != section.id) continue;
        final partItems =
            items.where((item) => item.subSectionId == part.id).toList();
        if (partItems.isNotEmpty) {
          parts.add(FoodPartNode(part: part, items: partItems));
        }
      }
      if (parts.isNotEmpty) {
        tree.add(FoodSectionNode(section: section, parts: parts));
      }
    }
    return tree;
  }

  /// Item id > the food codes that belong to it.
  Map<int, List<FoodCodeModel>> codesByItem() {
    final result = <int, List<FoodCodeModel>>{};
    for (final code in codes) {
      result.putIfAbsent(code.itemId, () => []).add(code);
    }
    return result;
  }
}
