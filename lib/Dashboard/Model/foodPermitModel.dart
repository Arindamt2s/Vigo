/// One food permit. The keys are the same in the API and the database.
class FoodPermitModel {
  const FoodPermitModel({
    required this.id,
    required this.permitNumber,
    required this.feeId,
    required this.isCateringFee,
    required this.isLateFee,
    required this.cateringFee,
    required this.lateFee,
    required this.permitFee,
    required this.totalFee,
    required this.isPermitFeePaid,
    required this.applicationDate,
    required this.expirationDate,
    required this.estName,
    required this.estPhone,
    required this.estAddress,
    required this.estCity,
    required this.estState,
    required this.estZip,
    required this.managerName,
    required this.managerPhone,
    required this.managerEmail,
    required this.ownerId,
    required this.isCopyEst,
    required this.isCopyOwner,
    required this.applicantName,
    required this.applicantAddress,
    required this.applicantCity,
    required this.applicantState,
    required this.applicantZip,
    required this.risk,
    required this.isRenewed,
    required this.permitStatus,
    required this.activeDate,
    required this.previousPermitStatus,
    required this.previousPermitId,
    required this.expPermitId,
    required this.createdBy,
    required this.updatedBy,
    required this.isActive,
    required this.isImport,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  final int id;
  final String permitNumber;
  final int? feeId;
  final bool isCateringFee;
  final bool isLateFee;
  final String cateringFee;
  final String lateFee;
  final String permitFee;
  final String totalFee;
  final bool isPermitFeePaid;
  final String applicationDate;
  final String expirationDate;
  final String estName;
  final String estPhone;
  final String estAddress;
  final String estCity;
  final String estState;
  final String estZip;
  final String managerName;
  final String managerPhone;
  final String managerEmail;
  final int? ownerId;
  final bool isCopyEst;
  final bool isCopyOwner;
  final String applicantName;
  final String applicantAddress;
  final String applicantCity;
  final String applicantState;
  final String applicantZip;
  final String risk;
  final bool isRenewed;
  final String permitStatus;
  final String activeDate;
  final String previousPermitStatus;
  final int? previousPermitId;
  final int? expPermitId;
  final int? createdBy;
  final int? updatedBy;
  final bool isActive;
  final bool isImport;
  final String createdAt;
  final String updatedAt;
  final String deletedAt;

  /// "826 North 6 1/2 Street, Terre Haute, IN 47807"
  String get fullAddress {
    final stateAndZip = '$estState $estZip'.trim();
    return [estAddress, estCity, stateAndZip]
        .where((part) => part.trim().isNotEmpty)
        .join(', ');
  }

  /// Reads both the API reply and a database row.
  factory FoodPermitModel.fromMap(Map<String, dynamic> map) {
    String text(String key) => map[key]?.toString() ?? '';
    // The API sends "" when a number is empty, so that becomes null.
    int? number(String key) => int.tryParse(text(key));
    bool flag(String key) => map[key] == 1 || map[key] == true;

    return FoodPermitModel(
      id: int.parse(text('id')),
      permitNumber: text('permit_number'),
      feeId: number('fee_id'),
      isCateringFee: flag('is_catering_fee'),
      isLateFee: flag('is_late_fee'),
      cateringFee: text('catering_fee'),
      lateFee: text('late_fee'),
      permitFee: text('permit_fee'),
      totalFee: text('total_fee'),
      isPermitFeePaid: flag('is_permit_fee_paid'),
      applicationDate: text('application_date'),
      expirationDate: text('expiration_date'),
      estName: text('est_name'),
      estPhone: text('est_phone'),
      estAddress: text('est_address'),
      estCity: text('est_city'),
      estState: text('est_state'),
      estZip: text('est_zip'),
      managerName: text('manager_name'),
      managerPhone: text('manager_phone'),
      managerEmail: text('manager_email'),
      ownerId: number('owner_id'),
      isCopyEst: flag('is_copy_est'),
      isCopyOwner: flag('is_copy_owner'),
      applicantName: text('applicant_name'),
      applicantAddress: text('applicant_address'),
      applicantCity: text('applicant_city'),
      applicantState: text('applicant_state'),
      applicantZip: text('applicant_zip'),
      risk: text('risk'),
      isRenewed: flag('renewed'),
      permitStatus: text('permit_status'),
      activeDate: text('active_date'),
      previousPermitStatus: text('previous_permit_status'),
      previousPermitId: number('previous_permit_id'),
      expPermitId: number('exp_permit_id'),
      createdBy: number('created_by'),
      updatedBy: number('updated_by'),
      isActive: flag('is_active'),
      isImport: flag('is_import'),
      createdAt: text('created_at'),
      updatedAt: text('updated_at'),
      deletedAt: text('deleted_at'),
    );
  }

  /// Used to save the permit. SQLite has no bool, so 1 or 0.
  Map<String, Object?> toMap() => {
        'id': id,
        'permit_number': permitNumber,
        'fee_id': feeId,
        'is_catering_fee': isCateringFee ? 1 : 0,
        'is_late_fee': isLateFee ? 1 : 0,
        'catering_fee': cateringFee,
        'late_fee': lateFee,
        'permit_fee': permitFee,
        'total_fee': totalFee,
        'is_permit_fee_paid': isPermitFeePaid ? 1 : 0,
        'application_date': applicationDate,
        'expiration_date': expirationDate,
        'est_name': estName,
        'est_phone': estPhone,
        'est_address': estAddress,
        'est_city': estCity,
        'est_state': estState,
        'est_zip': estZip,
        'manager_name': managerName,
        'manager_phone': managerPhone,
        'manager_email': managerEmail,
        'owner_id': ownerId,
        'is_copy_est': isCopyEst ? 1 : 0,
        'is_copy_owner': isCopyOwner ? 1 : 0,
        'applicant_name': applicantName,
        'applicant_address': applicantAddress,
        'applicant_city': applicantCity,
        'applicant_state': applicantState,
        'applicant_zip': applicantZip,
        'risk': risk,
        'renewed': isRenewed ? 1 : 0,
        'permit_status': permitStatus,
        'active_date': activeDate,
        'previous_permit_status': previousPermitStatus,
        'previous_permit_id': previousPermitId,
        'exp_permit_id': expPermitId,
        'created_by': createdBy,
        'updated_by': updatedBy,
        'is_active': isActive ? 1 : 0,
        'is_import': isImport ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };
}