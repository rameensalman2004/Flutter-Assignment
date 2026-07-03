import '../enums/gender.dart';

/// Data model representing an application user.
///
/// Note: for this academic demo, the password is stored in plain text in
/// local device storage (via SharedPreferences) purely to provide a working
/// "basic level" persistence layer without a real backend. This is NOT
/// appropriate for production use, where passwords must be hashed and
/// handled by a secure backend/auth service.
class UserModel {
  final String firstName;
  final String lastName;
  final String email;
  final String password;
  final Gender gender;

  UserModel({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
    required this.gender,
  });

  String get fullName => '$firstName $lastName';

  Map<String, dynamic> toJson() => {
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
        'gender': gender.name,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        firstName: json['firstName'] as String,
        lastName: json['lastName'] as String,
        email: json['email'] as String,
        password: json['password'] as String,
        gender: Gender.values.firstWhere(
          (g) => g.name == json['gender'],
          orElse: () => Gender.other,
        ),
      );
}
