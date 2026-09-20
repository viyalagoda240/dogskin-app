import '../core/formatters.dart';

class AppUser {
  final int id;
  final String role;
  final String fullName;
  final String email;
  final String? phone;

  AppUser({required this.id, required this.role, required this.fullName, required this.email, this.phone});

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: asInt(j['id'])!,
        role: j['role'] ?? 'owner',
        fullName: j['full_name'] ?? '',
        email: j['email'] ?? '',
        phone: j['phone'],
      );

  String get firstName => fullName.split(' ').first;
}
