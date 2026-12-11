import '../../../core/constants/app_strings.dart';
import '../bloc/login_bloc.dart';

class LoginViewModel {
  const LoginViewModel();

  String? validateUsername(String? value) {
    return value == null || value.trim().isEmpty
        ? AppStrings.usernameRequired
        : null;
  }

  String? validatePassword(String? value) {
    return value == null || value.isEmpty ? AppStrings.passwordRequired : null;
  }

  bool canSubmit(String username, String password) =>
      validateUsername(username) == null && validatePassword(password) == null;

  String? errorMessage(LoginState state) => switch (state) {
    LoginState.invalidCredentials => AppStrings.invalidCredentials,
    LoginState.networkFailure => AppStrings.networkError,
    LoginState.failure => AppStrings.loginUnavailable,
    _ => null,
  };
}
