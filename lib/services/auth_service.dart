import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService(this._prefs, {FlutterSecureStorage? secure})
      : _secure = secure ?? const FlutterSecureStorage();

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  static const _profileKey = 'user_profile';
  static const _tokenKey = 'session_token';
  static const _passwordKey = 'password_hash';

  bool get hasAccount => savedProfile != null;

  UserProfile? get savedProfile {
    final raw = _prefs.getString(_profileKey);
    if (raw == null) return null;

    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<UserProfile?> restore() async {
    final token = await _secure.read(key: _tokenKey);
    if (token == null || token.isEmpty) return null;
    return savedProfile;
  }

  Future<UserProfile> signUp({
    required String name,
    required String email,
    required String password,
    String bio = '',
  }) async {
    final cleanEmail = _cleanEmail(email);
    _check(name: name, email: cleanEmail, password: password);

    final profile = UserProfile(
      name: name.trim(),
      email: cleanEmail,
      bio: bio.trim(),
      createdAt: DateTime.now(),
    );

    await _prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    await _secure.write(key: _passwordKey, value: _hash(cleanEmail, password));
    await _startSession();

    return profile;
  }

  Future<UserProfile> logIn(String email, String password) async {
    final cleanEmail = _cleanEmail(email);
    final profile = savedProfile;

    if (profile == null || profile.email != cleanEmail) {
      throw const AuthException('No profile with this email on this device.');
    }

    final stored = await _secure.read(key: _passwordKey);
    if (stored != _hash(cleanEmail, password)) {
      throw const AuthException('Wrong password.');
    }

    await _startSession();
    return profile;
  }

  Future<void> logOut() async {
    await _secure.delete(key: _tokenKey);
  }

  Future<UserProfile> update(UserProfile profile) async {
    if (profile.name.trim().isEmpty) {
      throw const AuthException('Name cannot be empty.');
    }
    await _prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    return profile;
  }

  String _cleanEmail(String email) => email.trim().toLowerCase();

  void _check({
    required String name,
    required String email,
    required String password,
  }) {
    if (name.trim().length < 2) {
      throw const AuthException('Enter your name.');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      throw const AuthException('Enter a valid email.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
  }

  String _hash(String email, String password) {
    return sha256.convert(utf8.encode('$email:$password:culinary')).toString();
  }

  Future<void> _startSession() async {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    await _secure.write(key: _tokenKey, value: base64UrlEncode(bytes));
  }
}