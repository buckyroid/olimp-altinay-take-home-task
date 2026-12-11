import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/i_login_repository.dart';

enum LoginState {
  restoring,
  initial,
  submitting,
  success,
  signingOut,
  signOutFailure,
  invalidCredentials,
  networkFailure,
  failure,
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

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(this._repository) : super(LoginState.restoring) {
    on<_RestoreSession>((_, emit) => _restoreSession(emit));
    on<SessionExpired>((_, emit) {
      if (state != LoginState.submitting) emit(LoginState.initial);
    });
    on<LoginSubmitted>(_onSubmitted);
    on<LogoutRequested>(_onLogoutRequested);
    add(const _RestoreSession());
  }

  final ILoginRepository _repository;

  Future<void> _restoreSession(Emitter<LoginState> emit) async {
    try {
      final hasSession = await _repository.hasStoredSession();
      if (state == LoginState.restoring) {
        emit(hasSession ? LoginState.success : LoginState.initial);
      }
    } on Exception {
      if (state == LoginState.restoring) emit(LoginState.failure);
    }
  }

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    if (state != LoginState.initial &&
        state != LoginState.invalidCredentials &&
        state != LoginState.networkFailure &&
        state != LoginState.failure) {
      return;
    }

    emit(LoginState.submitting);
    try {
      await _repository.signIn(
        username: event.username.trim(),
        password: event.password,
      );
      emit(LoginState.success);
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
    if (state != LoginState.success && state != LoginState.signOutFailure) {
      return;
    }
    emit(LoginState.signingOut);
    try {
      await _repository.signOut();
      if (state == LoginState.signingOut) emit(LoginState.initial);
    } on Exception {
      if (state == LoginState.signingOut) emit(LoginState.signOutFailure);
    }
  }
}
