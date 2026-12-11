import 'i_login_repository.dart';
import 'login_service.dart';
import 'secure_token_storage.dart';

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
    final tokens = await _service.signIn(
      username: username,
      password: password,
    );
    await _storage.save(tokens);
  }

  void close() => _service.close();
}
