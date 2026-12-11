import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/i_login_repository.dart';

enum LoginState {
  restoring,
  initial,
  submitting,
  success,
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

final class LoginSubmitted extends LoginEvent {
  const LoginSubmitted({required this.username, required this.password});

  final String username;
  final String password;
}

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(this._repository) : super(LoginState.restoring) {
    on<_RestoreSession>(_onRestoreSession);
    on<LoginSubmitted>(_onSubmitted);
    add(const _RestoreSession());
  }

  final ILoginRepository _repository;

  Future<void> _onRestoreSession(
    _RestoreSession event,
    Emitter<LoginState> emit,
  ) async {
    try {
      final hasSession = await _repository.hasStoredSession();
      emit(hasSession ? LoginState.success : LoginState.initial);
    } on Exception {
      emit(LoginState.failure);
    }
  }

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    if (state == LoginState.restoring ||
        state == LoginState.submitting ||
        state == LoginState.success) {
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
}
