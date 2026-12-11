import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/login_bloc.dart';
import 'login_view_model.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.sky,
        body: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: AppColors.white,
            child: LayoutBuilder(
              builder: (context, viewport) {
                return SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: viewport.maxHeight),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!keyboardOpen && viewport.maxHeight > 460)
                              ConstrainedBox(
                                constraints: BoxConstraints(maxHeight: viewport.maxHeight * .35),
                                child: Image.asset(
                                  'assets/login/catalog_shelf.webp',
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(24, 20, 24, 32 + MediaQuery.paddingOf(context).bottom),
                              child: BlocBuilder<LoginBloc, LoginState>(
                                builder: (context, state) => switch (state) {
                                  LoginState.restoring => const Center(child: CircularProgressIndicator()),
                                  LoginState.success ||
                                  LoginState.signingOut ||
                                  LoginState.signOutFailure => _SignedInPanel(state: state),
                                  _ => _LoginForm(state: state),
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SignedInPanel extends StatelessWidget {
  const _SignedInPanel({required this.state});

  final LoginState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final signingOut = state == LoginState.signingOut;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          header: true,
          child: Text(AppStrings.signedIn, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: signingOut ? null : () => context.read<LoginBloc>().add(const LogoutRequested()),
          child: Text(signingOut ? AppStrings.signingOut : AppStrings.signOut),
        ),
        if (state == LoginState.signOutFailure)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(AppStrings.signOutFailed, style: TextStyle(color: theme.colorScheme.error)),
            ),
          ),
      ],
    );
  }
}

class _LoginForm extends StatefulWidget {
  const _LoginForm({required this.state});

  final LoginState state;

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  static const _viewModel = LoginViewModel();
  String _username = '';
  String _password = '';
  bool _hidePassword = true;

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<LoginBloc>().add(LoginSubmitted(username: _username, password: _password));
  }

  @override
  Widget build(BuildContext context) {
    final submitting = widget.state == LoginState.submitting;
    final canSubmit = !submitting && _viewModel.canSubmit(_username, _password);
    final error = _viewModel.errorMessage(widget.state);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: const Text(
            AppStrings.loginTitle,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 44,
              fontWeight: FontWeight.w700,
              height: 1.05,
              letterSpacing: -1.6,
            ),
          ),
        ),
        const SizedBox(height: 28),
        _LabeledField(
          label: AppStrings.username,
          child: TextFormField(
            enabled: !submitting,
            onChanged: (text) => setState(() => _username = text),
            validator: _viewModel.validateUsername,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: 20),
        _LabeledField(
          label: AppStrings.password,
          child: TextFormField(
            enabled: !submitting,
            onChanged: (text) => setState(() => _password = text),
            onFieldSubmitted: (_) {
              if (canSubmit) _submit();
            },
            validator: _viewModel.validatePassword,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            obscureText: _hidePassword,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              suffixIcon: IconButton(
                tooltip: _hidePassword ? AppStrings.showPassword : AppStrings.hidePassword,
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                icon: Icon(
                  _hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Semantics(
              liveRegion: true,
              child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ),
        const SizedBox(height: 32),
        FilledButton(
          onPressed: canSubmit ? _submit : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.cobalt,
            foregroundColor: AppColors.white,
            disabledBackgroundColor: AppColors.cobalt.withValues(alpha: 0.82),
            disabledForegroundColor: AppColors.white,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
          ),
          child: Text(submitting ? AppStrings.signingIn : AppStrings.signIn),
        ),
      ],
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.fieldOutline),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: InputDecorationTheme(
            data: InputDecorationThemeData(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.cobalt, width: 2)),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}
