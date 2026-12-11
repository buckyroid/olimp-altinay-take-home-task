import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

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
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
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
                                constraints: BoxConstraints(
                                  maxHeight: viewport.maxHeight * .35,
                                ),
                                child: Image.asset(
                                  'assets/login/catalog_shelf.webp',
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                24,
                                20,
                                24,
                                32 + MediaQuery.paddingOf(context).bottom,
                              ),
                              child: BlocBuilder<LoginBloc, LoginState>(
                                builder: (_, state) {
                                  if (state == LoginState.restoring ||
                                      state.hasSession) {
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  }
                                  return LoginForm(state: state);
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
