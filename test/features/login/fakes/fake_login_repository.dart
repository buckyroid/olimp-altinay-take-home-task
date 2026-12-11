import 'package:olimp_2_interview/features/login/data/i_login_repository.dart';

class FakeLoginRepository implements ILoginRepository {
  FakeLoginRepository(this.onSignIn, {this.onHasStoredSession});

  final Future<void> Function(String username, String password) onSignIn;
  final Future<bool> Function()? onHasStoredSession;

  @override
  Future<bool> hasStoredSession() async =>
      await onHasStoredSession?.call() ?? false;

  @override
  Future<void> signIn({required String username, required String password}) {
    return onSignIn(username, password);
  }
}
