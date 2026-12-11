enum LoginException implements Exception {
  invalidCredentials,
  network,
  service,
}

abstract interface class ILoginRepository {
  Future<bool> hasStoredSession();
  Future<void> signIn({required String username, required String password});
  Future<void> signOut();
}
