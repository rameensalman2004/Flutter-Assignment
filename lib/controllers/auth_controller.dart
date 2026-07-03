import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../enums/auth_status.dart';
import '../models/user_model.dart';

/// Controller/service layer that owns all authentication business logic
/// (registration, login, logout, and basic session persistence).
///
/// UI screens should never talk to SharedPreferences or manage the user
/// list directly -- they only call methods on this controller and react
/// to its exposed state via [ChangeNotifier].
class AuthController extends ChangeNotifier {
  List<UserModel> _registeredUsers = [];
  UserModel? _currentUser;
  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;

  static const _keyRememberMe = 'remember_me';
  static const _keyEmail = 'session_email';
  static const _keyUsers = 'registered_users';

  UserModel? get currentUser => _currentUser;
  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;

  Future<void> _loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUsers);
    if (raw != null) {
      final list = jsonDecode(raw) as List<dynamic>;
      _registeredUsers = list
          .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
  }

  Future<void> _saveUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_registeredUsers.map((u) => u.toJson()).toList());
    await prefs.setString(_keyUsers, raw);
  }

  /// Registers a new user. Returns `false` (with [errorMessage] set) if an
  /// account with the same email already exists.
  Future<bool> register(UserModel user) async {
    await _loadUsers();

    final alreadyExists = _registeredUsers.any(
      (u) => u.email.toLowerCase() == user.email.toLowerCase(),
    );

    if (alreadyExists) {
      _errorMessage = 'An account with this email already exists';
      notifyListeners();
      return false;
    }

    _registeredUsers.add(user);
    await _saveUsers();

    _errorMessage = null;
    notifyListeners();
    return true;
  }

  /// Attempts to log the user in with [email] / [password]. When
  /// [rememberMe] is true, the session is persisted so it survives an
  /// app restart (basic-level persistence using SharedPreferences).
  Future<bool> login(String email, String password, bool rememberMe) async {
    _status = AuthStatus.authenticating;
    notifyListeners();

    await _loadUsers();
    await Future.delayed(const Duration(milliseconds: 400));

    UserModel? match;
    for (final user in _registeredUsers) {
      if (user.email.toLowerCase() == email.toLowerCase() &&
          user.password == password) {
        match = user;
        break;
      }
    }

    if (match == null) {
      _status = AuthStatus.error;
      _errorMessage = 'Invalid email or password';
      notifyListeners();
      return false;
    }

    _currentUser = match;
    _status = AuthStatus.authenticated;
    _errorMessage = null;

    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setBool(_keyRememberMe, true);
      await prefs.setString(_keyEmail, match.email);
    } else {
      await prefs.remove(_keyRememberMe);
      await prefs.remove(_keyEmail);
    }

    notifyListeners();
    return true;
  }

  /// Called at app startup. Restores a previously "remembered" session,
  /// if one exists, without requiring the user to re-enter credentials.
  Future<UserModel?> tryRestoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_keyRememberMe) ?? false;
    if (!remember) return null;

    final email = prefs.getString(_keyEmail);
    if (email == null) return null;

    await _loadUsers();
    final matches =
        _registeredUsers.where((u) => u.email.toLowerCase() == email.toLowerCase());
    if (matches.isEmpty) return null;

    _currentUser = matches.first;
    _status = AuthStatus.authenticated;
    notifyListeners();
    return _currentUser;
  }

  /// Logs the current user out and clears any persisted session.
  Future<void> logout() async {
    _currentUser = null;
    _status = AuthStatus.unauthenticated;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyRememberMe);
    await prefs.remove(_keyEmail);

    notifyListeners();
  }
}
