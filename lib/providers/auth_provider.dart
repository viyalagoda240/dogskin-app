import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/token_storage.dart';
import '../models/user.dart';

enum AuthStatus { unknown, unauthenticated, authenticated }

/// Login state for the whole app.
class AuthProvider extends ChangeNotifier {
  final ApiClient api;
  final TokenStorage storage;

  AuthStatus status = AuthStatus.unknown;
  AppUser? user;
  String? startupError; // e.g. server unreachable on app start

  AuthProvider(this.api, this.storage) {
    api.onSessionExpired = () {
      if (status == AuthStatus.authenticated) _setLoggedOut();
    };
  }

  /// Called once on app start.
  Future<void> bootstrap() async {
    startupError = null;
    if (!await storage.hasSession) return _setLoggedOut();
    try {
      final r = await api.get('/auth/me');
      _setUser(r['user']);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        startupError = e.message;
        notifyListeners();
      } else {
        await storage.clear();
        _setLoggedOut();
      }
    }
  }

  Future<void> login(String email, String password) async {
    final r = await api.post('/auth/login', data: {'email': email.trim(), 'password': password});
    await _handleAuthResponse(r);
  }

  Future<void> register({required String fullName, required String email, required String password, String? phone}) async {
    await api.post('/auth/register', data: {
      'full_name': fullName.trim(),
      'email': email.trim(),
      'password': password,
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
    });
  }

  Future<void> verifyEmail(String email, String code) async {
    final r = await api.post('/auth/verify-email', data: {'email': email.trim(), 'code': code.trim()});
    await _handleAuthResponse(r);
  }

  Future<void> resendCode(String email, {String purpose = 'verify_email'}) =>
      api.post('/auth/resend-code', data: {'email': email.trim(), 'purpose': purpose});

  Future<void> forgotPassword(String email) => api.post('/auth/forgot-password', data: {'email': email.trim()});

  Future<void> resetPassword(String email, String code, String newPassword) => api.post('/auth/reset-password',
      data: {'email': email.trim(), 'code': code.trim(), 'new_password': newPassword});

  Future<void> updateProfile({required String fullName, String? phone}) async {
    final r = await api.patch('/auth/me', data: {'full_name': fullName.trim(), 'phone': (phone ?? '').trim().isEmpty ? null : phone!.trim()});
    user = AppUser.fromJson(r['user']);
    notifyListeners();
  }

  Future<void> changePassword(String current, String next) =>
      api.post('/auth/change-password', data: {'current_password': current, 'new_password': next});

  Future<void> deleteAccount(String password) async {
    await api.delete('/auth/me', data: {'password': password});
    await storage.clear();
    _setLoggedOut();
  }

  Future<void> logout() async {
    final rt = await storage.refreshToken;
    if (rt != null) {
      try {
        await api.post('/auth/logout', data: {'refresh_token': rt});
      } catch (_) {/* offline logout is fine */}
    }
    await storage.clear();
    _setLoggedOut();
  }

  Future<void> _handleAuthResponse(Map<String, dynamic> r) async {
    final u = AppUser.fromJson(r['user']);
    if (u.role != 'owner') {
      // vets and admins use the web portal
      throw ApiException('This app is for dog owners. Vets and admins please use the web portal.', code: 'WRONG_APP');
    }
    await storage.save(r['access_token'], r['refresh_token']);
    user = u;
    status = AuthStatus.authenticated;
    notifyListeners();
  }

  void _setUser(Map<String, dynamic> json) {
    final u = AppUser.fromJson(json);
    if (u.role != 'owner') {
      storage.clear();
      return _setLoggedOut();
    }
    user = u;
    status = AuthStatus.authenticated;
    notifyListeners();
  }

  void _setLoggedOut() {
    user = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
