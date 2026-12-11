import 'package:dio/dio.dart';

import '../../auth/data/login_tokens.dart';
import '../../auth/data/secure_token_storage.dart';
import 'i_login_repository.dart';
import 'login_service.dart';
import 'models/login_request.dart';

class LoginRepository implements ILoginRepository {
  LoginRepository(this._service, this._storage);

  final LoginService _service;
  final SecureTokenStorage _storage;

  @override
  Future<bool> hasStoredSession() async => await _storage.read() != null;

  @override
  Future<void> signIn({
    required String username,
    required String password,
  }) async {
    final tokens = await _requestLoginTokens(
      LoginRequest(username: username, password: password),
    );
    await _storage.save(tokens);
  }

  Future<LoginTokens> _requestLoginTokens(LoginRequest request) async {
    try {
      return await _service.signIn(request);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 400 || status == 401) {
        throw LoginException.invalidCredentials;
      }
      throw switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.badCertificate => LoginException.network,
        _ => LoginException.service,
      };
    } on FormatException {
      throw LoginException.service;
    } on TypeError {
      throw LoginException.service;
    }
  }

  @override
  Future<void> signOut() => _storage.clear();
}
