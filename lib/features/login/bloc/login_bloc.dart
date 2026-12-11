import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../data/i_login_repository.dart';

enum LoginState {
  restoring,
  signedOut,
  submitting,
  signedIn,
  signingOut,
  signOutFailure,
  invalidCredentials,
  networkFailure,
  failure;

  bool get hasSession =>
      this == signedIn || this == signingOut || this == signOutFailure;

  bool get canStartSignIn =>
      this == signedOut ||
      this == invalidCredentials ||
      this == networkFailure ||
      this == failure;
}

sealed class LoginEvent {
  const LoginEvent();
}

final class _RestoreSession extends LoginEvent {
  const _RestoreSession();
}

final class SessionExpired extends LoginEvent {
  const SessionExpired();
}

final class LoginSubmitted extends LoginEvent {
  const LoginSubmitted({required this.username, required this.password});

  final String username;
  final String password;
}

final class LogoutRequested extends LoginEvent {
  const LogoutRequested();
}

@lazySingleton
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(this._repository) : super(LoginState.restoring) {
    on<_RestoreSession>((_, emit) => _restoreSession(emit));
    on<SessionExpired>((_, emit) {
      if (state != LoginState.submitting) emit(LoginState.signedOut);
    });
    on<LoginSubmitted>(_onSubmitted);
    on<LogoutRequested>(_onLogoutRequested);
    add(const _RestoreSession());
  }

  final ILoginRepository _repository;

  @override
  @disposeMethod
  Future<void> close() => super.close();

  Future<void> _restoreSession(Emitter<LoginState> emit) async {
    try {
      final hasSession = await _repository.hasStoredSession();
      if (state == LoginState.restoring) {
        emit(hasSession ? LoginState.signedIn : LoginState.signedOut);
      }
    } on Exception {
      if (state == LoginState.restoring) emit(LoginState.failure);
    }
  }

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    if (!state.canStartSignIn) return;

    emit(LoginState.submitting);
    try {
      await _repository.signIn(
        username: event.username.trim(),
        password: event.password,
      );
      emit(LoginState.signedIn);
    } on LoginException catch (error) {
      emit(switch (error) {
        LoginException.invalidCredentials => LoginState.invalidCredentials,
        LoginException.network => LoginState.networkFailure,
        LoginException.service => LoginState.failure,
      });
    } on Exception {
      emit(LoginState.failure);
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<LoginState> emit,
  ) async {
    if (state != LoginState.signedIn && state != LoginState.signOutFailure) {
      return;
    }
    emit(LoginState.signingOut);
    try {
      await _repository.signOut();
      if (state == LoginState.signingOut) emit(LoginState.signedOut);
    } on Exception {
      if (state == LoginState.signingOut) emit(LoginState.signOutFailure);
    }
  }
}
