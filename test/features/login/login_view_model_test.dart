import 'package:flutter_test/flutter_test.dart';
import 'package:olimp_2_interview/core/constants/app_strings.dart';
import 'package:olimp_2_interview/features/login/presentation/login_view_model.dart';

void main() {
  const viewModel = LoginViewModel();

  test('Username must contain a non-whitespace character', () {
    for (final username in [null, '', '  \t ']) {
      expect(viewModel.validateUsername(username), AppStrings.usernameRequired);
    }
    expect(viewModel.validateUsername('emilys'), isNull);
    expect(viewModel.validateUsername(' emilys '), isNull);
  });

  test('Password must be present; spaces and short passwords are valid', () {
    expect(viewModel.validatePassword(null), AppStrings.passwordRequired);
    expect(viewModel.validatePassword(''), AppStrings.passwordRequired);
    expect(viewModel.validatePassword('   '), isNull);
    expect(viewModel.validatePassword('x'), isNull);
  });
}
