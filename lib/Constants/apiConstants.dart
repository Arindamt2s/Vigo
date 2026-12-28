abstract final class ApiConstants {
  static const baseUrl = 'https://stage-vigo.i2g12.com/api';

  static const login = '$baseUrl/login';

  // All of these need the access token.
  static const foodPermitList = '$baseUrl/food/permit-list';
  static const foodSections = '$baseUrl/food/sections';
  static const foodSubSections = '$baseUrl/food/sub-sections';
  static const foodItems = '$baseUrl/food/items';
  static const foodCodes = '$baseUrl/food/get-food-codes';
  static const foodPurposes = '$baseUrl/food/purpose';

  // Submit 1, 2 and 3 of a food inspection.
  static const foodInspection = '$baseUrl/food/inspection';
  static const foodInspectionDetails = '$baseUrl/food/inspection-details';
  static const foodInspectionTemperatures =
      '$baseUrl/food/inspection-temp-submit';

  static const timeout = Duration(seconds: 30);

  /// Longer, because photos and signatures are uploaded.
  static const submitTimeout = Duration(seconds: 90);
}
