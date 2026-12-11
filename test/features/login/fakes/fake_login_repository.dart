import 'package:olimp_2_interview/features/login/data/i_login_repository.dart';

class FakeLoginRepository implements ILoginRepository {
  FakeLoginRepository(this.onSignIn, {this.onHasStoredSession, this.onSignOut});

  final Future<void> Function(String username, String password) onSignIn;
  final Future<bool> Function()? onHasStoredSession;
  final Future<void> Function()? onSignOut;

  @override
  Future<bool> hasStoredSession() async =>
      await onHasStoredSession?.call() ?? false;

  @override
  Future<void> signOut() async => onSignOut?.call();

  @override
  Future<void> signIn({required String username, required String password}) {
    return onSignIn(username, password);
  }
}
