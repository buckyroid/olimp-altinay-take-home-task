import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/login_bloc.dart';
import 'widgets/login_form.dart';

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
                                  LoginState.signedIn ||
                                  LoginState.signingOut ||
                                  LoginState.signOutFailure => _SignedInPanel(state: state),
                                  _ => LoginForm(state: state),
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
