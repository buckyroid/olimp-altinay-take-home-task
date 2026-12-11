import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../auth/data/login_tokens.dart';
import '../../auth/data/secure_token_storage.dart';
import 'i_login_repository.dart';
import 'login_service.dart';
import 'models/login_request.dart';
import 'models/refresh_token_request.dart';

@lazySingleton
class LoginRepository implements ILoginRepository {
  LoginRepository(this._service, this._storage);

  final LoginService _service;
  final SecureTokenStorage _storage;
  Future<void> _lastStorageTask = Future.value();
  SessionAccess? _current;
  bool _loaded = false;

  @override
  Future<bool> hasStoredSession() async => await currentSession() != null;

  @override
  Future<void> signIn({
    required String username,
    required String password,
  }) async {
    final tokens = await _requestLoginTokens(
      LoginRequest(username: username, password: password),
    );
    await _queueStorageTask(() async {
      await _storage.save(tokens);
      _current?.cancelToken.cancel();
      _current = SessionAccess._(tokens, CancelToken());
      _loaded = true;
    });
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
  Future<void> signOut() => _queueStorageTask(() async {
    await _storage.clear();
    _current?.cancelToken.cancel();
    _current = null;
    _loaded = true;
  });

  Future<SessionAccess?> currentSession() => _queueStorageTask(() async {
    if (!_loaded) {
      final tokens = await _storage.read();
      if (tokens != null) _current = SessionAccess._(tokens, CancelToken());
      _loaded = true;
    }
    return _current;
  });

  Future<SessionAccess?> refreshAfterUnauthorized(
    SessionAccess rejected,
  ) async {
    final current = _current;
    if (current == null || current.cancelToken != rejected.cancelToken) {
      return null;
    }
    if (current != rejected) return current;
    return current._pendingRefresh ??= _refresh(current);
  }

  Future<SessionAccess?> _refresh(SessionAccess rejected) async {
    try {
      final tokens = await _service.refresh(
        RefreshTokenRequest(refreshToken: rejected._tokens.refreshToken),
        cancelToken: rejected.cancelToken,
      );
      return await _queueStorageTask(() async {
        if (_current != rejected) return null;
        await _storage.save(tokens);
        return _current = SessionAccess._(tokens, rejected.cancelToken);
      });
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> expire(SessionAccess rejected, void Function() onExpired) =>
      _queueStorageTask(() async {
        if (_current != rejected) return;
        rejected.cancelToken.cancel();
        _current = null;
        onExpired();
        await _storage.clear();
      });

  // Serialize storage changes so a late refresh cannot overwrite a new login
  // or restore tokens after logout. Network requests run outside this queue.
  Future<T> _queueStorageTask<T>(Future<T> Function() task) {
    final result = _lastStorageTask.then((_) => task());
    _lastStorageTask = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @disposeMethod
  void dispose() {
    _current?.cancelToken.cancel();
    _current = null;
  }
}

/// The access token used by a particular request, tied to its original login.
class SessionAccess {
  SessionAccess._(this._tokens, this.cancelToken);

  final LoginTokens _tokens;
  final CancelToken cancelToken;
  Future<SessionAccess?>? _pendingRefresh;

  String get token => _tokens.accessToken;
}
