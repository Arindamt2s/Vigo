import 'package:vigo/Database/Storage/userModel.dart';


/// The parsed reply from the login API.
class LoginResponse {
  const LoginResponse({
    required this.success,
    this.token,
    this.user,
    this.message,
  });

  final bool success;
  final String? token;
  final UserModel? user;
  final String? message;

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final token = json['access_token'];
    final message = json['message'];

    return LoginResponse(
      success: json['status'] == true,
      token: token is String && token.isNotEmpty ? token : null,
      user: data is Map<String, dynamic> && data['id'] != null
          ? UserModel.fromMap(data)
          : null,
      message: message is String && message.isNotEmpty ? message : null,
    );
  }
}