import 'dart:convert';

/// Simple User model for the mock backend
class User {
  final String id;
  final String name;
  final String email;
  final String dob; // stored as ISO date string
  final String gender;
  final String institution;
  final String
  password; // plaintext for mock only, do not store like this in real apps
  final String? token; // optional token when using server auth

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.dob,
    required this.gender,
    required this.institution,
    required this.password,
    this.token,
  });

  // Convert User to map for storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'dob': dob,
      'gender': gender,
      'institution': institution,
      'password': password,
      'token': token,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      dob: map['dob'] ?? '',
      gender: map['gender'] ?? '',
      institution: map['institution'] ?? '',
      password: map['password'] ?? '',
      token: map['token'],
    );
  }

  String toJson() => json.encode(toMap());

  factory User.fromJson(String source) => User.fromMap(json.decode(source));
}
