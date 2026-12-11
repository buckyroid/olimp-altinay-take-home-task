import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'login_tokens.dart';

class SecureTokenStorage {
  const SecureTokenStorage([
    this._storage = const FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.unlocked_this_device,
      ),
    ),
  ]);

  static const _sessionKey = 'login.session';
  final FlutterSecureStorage _storage;

  Future<void> save(LoginTokens tokens) =>
      _storage.write(key: _sessionKey, value: jsonEncode(tokens.toJson()));

  Future<void> clear() async {
    try {
      await _storage.delete(key: _sessionKey);
    } on PlatformException {
      // Overwriting the same record also removes both credentials.
      await _storage.write(key: _sessionKey, value: '');
    }
  }

  Future<LoginTokens?> read() async {
    final value = await _storage.read(key: _sessionKey);
    if (value == null || value.isEmpty) return null;

    try {
      return LoginTokens.fromJson(jsonDecode(value));
    } on FormatException {
      await clear();
      return null;
    }
  }
}
