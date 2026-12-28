import 'package:vigo/Dashboard/Model/foodPermitModel.dart';

/// Photos and food code rows on each item.
const foodPhotoSlots = 2;
const foodCodeSlots = 5;

/// Marks the temperatures as sent, in the same table as the sent items.
const foodTemperaturesSentId = 0;

/// One inspection. Empty text or 0 means "not filled yet".
/// Dates are saved as yyyy-MM-dd and times as HH:mm.
class FoodInspectionModel {
  const FoodInspectionModel({
    this.id = 0,
    this.serverId = 0,
    this.userId = 0,
    this.permitId = 0,
    this.permitNumber = '',
    this.businessName = '',
    this.permitHolder = '',
    this.address = '',
    this.city = '',
    this.state = '',
    this.zip = '',
    this.phone = '',
    this.risk = '',
    this.personInCharge = '',
    this.inspectionDate = '',
    this.timeIn = '',
    this.timeOut = '',
    this.inspectorName = '',
    this.followUpDate = '',
    this.purposeId = 0,
    this.purposeName = '',
    this.comments = '',
    this.picSignature = '',
    this.picSignDate = '',
    this.picName = '',
    this.inspectorSignature = '',
    this.inspectorSignDate = '',
    this.inspectedBy = '',
    this.currentStep = 0,
    this.updatedAt = '',
  });

  /// Starts a new inspection with the details of [permit].
  factory FoodInspectionModel.fromPermit(
    FoodPermitModel permit, {
    required int userId,
    required String userName,
  }) {
    return FoodInspectionModel(
      userId: userId,
      permitId: permit.id,
      permitNumber: permit.permitNumber,
      businessName: permit.estName,
      permitHolder: permit.applicantName,
      address: permit.estAddress,
      city: permit.estCity,
      state: permit.estState,
      zip: permit.estZip,
      phone: permit.estPhone,
      risk: permit.risk,
      inspectorName: userName,
      inspectedBy: userName,
    );
  }

  /// Id in this app's database. 0 until it is saved the first time.
  final int id;

  /// The inspectionId from Submit 1. 0 until the server has created it.
  final int serverId;
  final int userId;
  final int permitId;
  final String permitNumber;
  final String businessName;
  final String permitHolder;
  final String address;
  final String city;
  final String state;
  final String zip;
  final String phone;
  final String risk;
  final String personInCharge;
  final String inspectionDate;
  final String timeIn;
  final String timeOut;
  final String inspectorName;
  final String followUpDate;
  final int purposeId;
  final String purposeName;
  final String comments;

  /// Signature files, relative to the app's documents folder.
  final String picSignature;
  final String picSignDate;
  final String picName;
  final String inspectorSignature;
  final String inspectorSignDate;

  /// The logged-in user, printed next to the inspector's signature.
  final String inspectedBy;

  /// The furthest tab that was opened.
  final int currentStep;
  final String updatedAt;

  FoodInspectionModel copyWith({
    int? id,
    int? serverId,
    String? personInCharge,
    String? inspectionDate,
    String? timeIn,
    String? timeOut,
    String? inspectorName,
    String? followUpDate,
    int? purposeId,
    String? purposeName,
    String? comments,
    String? picSignature,
    String? picSignDate,
    String? picName,
    String? inspectorSignature,
    String? inspectorSignDate,
    int? currentStep,
  }) {
    return FoodInspectionModel(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      userId: userId,
      permitId: permitId,
      permitNumber: permitNumber,
      businessName: businessName,
      permitHolder: permitHolder,
      address: address,
      city: city,
      state: state,
      zip: zip,
      phone: phone,
      risk: risk,
      personInCharge: personInCharge ?? this.personInCharge,
      inspectionDate: inspectionDate ?? this.inspectionDate,
      timeIn: timeIn ?? this.timeIn,
      timeOut: timeOut ?? this.timeOut,
      inspectorName: inspectorName ?? this.inspectorName,
      followUpDate: followUpDate ?? this.followUpDate,
      purposeId: purposeId ?? this.purposeId,
      purposeName: purposeName ?? this.purposeName,
      comments: comments ?? this.comments,
      picSignature: picSignature ?? this.picSignature,
      picSignDate: picSignDate ?? this.picSignDate,
      picName: picName ?? this.picName,
      inspectorSignature: inspectorSignature ?? this.inspectorSignature,
      inspectorSignDate: inspectorSignDate ?? this.inspectorSignDate,
      inspectedBy: inspectedBy,
      currentStep: currentStep ?? this.currentStep,
      updatedAt: updatedAt,
    );
  }

  factory FoodInspectionModel.fromMap(Map<String, dynamic> map) {
    String text(String key) => map[key]?.toString() ?? '';
    int number(String key) => int.tryParse(text(key)) ?? 0;

    return FoodInspectionModel(
      id: number('id'),
      serverId: number('server_id'),
      userId: number('user_id'),
      permitId: number('permit_id'),
      permitNumber: text('permit_number'),
      businessName: text('business_name'),
      permitHolder: text('permit_holder'),
      address: text('address'),
      city: text('city'),
      state: text('state'),
      zip: text('zip'),
      phone: text('phone'),
      risk: text('risk'),
      personInCharge: text('person_in_charge'),
      inspectionDate: text('inspection_date'),
      timeIn: text('time_in'),
      timeOut: text('time_out'),
      inspectorName: text('inspector_name'),
      followUpDate: text('follow_up_date'),
      purposeId: number('purpose_id'),
      purposeName: text('purpose_name'),
      comments: text('comments'),
      picSignature: text('pic_signature'),
      picSignDate: text('pic_sign_date'),
      picName: text('pic_name'),
      inspectorSignature: text('inspector_signature'),
      inspectorSignDate: text('inspector_sign_date'),
      inspectedBy: text('inspected_by'),
      currentStep: number('current_step'),
      updatedAt: text('updated_at'),
    );
  }

  /// The id and updated_at are set by DBManager.
  Map<String, Object?> toMap() => {
        'server_id': serverId,
        'user_id': userId,
        'permit_id': permitId,
        'permit_number': permitNumber,
        'business_name': businessName,
        'permit_holder': permitHolder,
        'address': address,
        'city': city,
        'state': state,
        'zip': zip,
        'phone': phone,
        'risk': risk,
        'person_in_charge': personInCharge,
        'inspection_date': inspectionDate,
        'time_in': timeIn,
        'time_out': timeOut,
        'inspector_name': inspectorName,
        'follow_up_date': followUpDate,
        'purpose_id': purposeId,
        'purpose_name': purposeName,
        'comments': comments,
        'pic_signature': picSignature,
        'pic_sign_date': picSignDate,
        'pic_name': picName,
        'inspector_signature': inspectorSignature,
        'inspector_sign_date': inspectorSignDate,
        'inspected_by': inspectedBy,
        'current_step': currentStep,
      };
}

/// One "Food Code / Description / Comments" row of an item.
/// The code text is saved too, so old reports never change.
class FoodCodeEntry {
  const FoodCodeEntry({
    this.foodCodeId = 0,
    this.code = '',
    this.description = '',
    this.comment = '',
  });

  final int foodCodeId;
  final String code;
  final String description;
  final String comment;

  bool get isEmpty => foodCodeId == 0 && comment.trim().isEmpty;
}

/// What the inspector entered for one item.
class FoodItemAnswer {
  const FoodItemAnswer({
    this.result = '',
    this.cos = false,
    this.repeat = false,
    this.photos = const ['', ''],
    this.codes = const [
      FoodCodeEntry(),
      FoodCodeEntry(),
      FoodCodeEntry(),
      FoodCodeEntry(),
      FoodCodeEntry(),
    ],
  });

  /// IN, OUT, NA, NO, or empty.
  final String result;

  /// Corrected on site. Only with OUT.
  final bool cos;

  /// Repeat violation. Only with OUT.
  final bool repeat;

  /// Photo files, relative to the app's documents folder. Empty = no photo.
  final List<String> photos;
  final List<FoodCodeEntry> codes;

  bool get isEmpty =>
      result.isEmpty &&
      photos.every((photo) => photo.isEmpty) &&
      codes.every((code) => code.isEmpty);

  /// True when the button [name] (IN, OUT, NA, NO, COS or R) is on.
  bool isOn(String name) => switch (name) {
        'COS' => cos,
        'R' => repeat,
        _ => result == name,
      };

  FoodItemAnswer copyWith({
    String? result,
    bool? cos,
    bool? repeat,
    List<String>? photos,
    List<FoodCodeEntry>? codes,
  }) {
    return FoodItemAnswer(
      result: result ?? this.result,
      cos: cos ?? this.cos,
      repeat: repeat ?? this.repeat,
      photos: photos ?? this.photos,
      codes: codes ?? this.codes,
    );
  }

  FoodItemAnswer withPhoto(int slot, String path) =>
      copyWith(photos: [...photos]..[slot] = path);

  FoodItemAnswer withCode(int slot, FoodCodeEntry entry) =>
      copyWith(codes: [...codes]..[slot] = entry);
}

/// One row of the Temperature Observations tab.
class FoodTemperatureEntry {
  const FoodTemperatureEntry({
    required this.key,
    this.location = '',
    this.temperature = '',
  });

  /// Keeps each row's text in place when another row is deleted.
  final int key;
  final String location;
  final String temperature;

  bool get isEmpty => location.trim().isEmpty && temperature.trim().isEmpty;
}
