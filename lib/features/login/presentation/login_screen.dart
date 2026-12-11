import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _hidePassword = true;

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
                              child: _buildForm(),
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

  Widget _buildForm() {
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
          child: TextField(
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: 20),
        _LabeledField(
          label: AppStrings.password,
          child: TextField(
            obscureText: _hidePassword,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              suffixIcon: IconButton(
                tooltip: _hidePassword
                    ? AppStrings.showPassword
                    : AppStrings.hidePassword,
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                icon: Icon(
                  _hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        FilledButton(
          onPressed: null,
          style: FilledButton.styleFrom(
            disabledBackgroundColor: AppColors.cobalt.withValues(alpha: 0.82),
            disabledForegroundColor: AppColors.white,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text(AppStrings.signIn),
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
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: InputDecorationTheme(
            data: InputDecorationThemeData(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 15,
              ),
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(color: AppColors.cobalt, width: 2),
              ),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}
