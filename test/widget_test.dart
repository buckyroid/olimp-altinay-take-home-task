import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:olimp_2_interview/core/constants/app_strings.dart';
import 'package:olimp_2_interview/main.dart';

void main() {
  testWidgets(
    'The sign-in fields and button are visible on a small screen after scrolling',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 560);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      expect(find.text(AppStrings.loginTitle), findsOneWidget);
      expect(find.text(AppStrings.username), findsOneWidget);
      expect(find.text(AppStrings.password), findsOneWidget);

      final submit = find.widgetWithText(FilledButton, AppStrings.signIn);
      await tester.ensureVisible(submit);
      expect(submit.hitTestable(), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Toggling password visibility preserves the entered password', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    final password = find.byType(EditableText).last;
    EditableText field() => tester.widget<EditableText>(password);
    expect(field().obscureText, isTrue);
    await tester.enterText(password, 'sample input');

    final show = find.byTooltip(AppStrings.showPassword);
    await tester.ensureVisible(show);
    await tester.tap(show);
    await tester.pump();
    expect(field().obscureText, isFalse);
    expect(field().controller.text, 'sample input');

    await tester.tap(find.byTooltip(AppStrings.hidePassword));
    await tester.pump();
    expect(field().obscureText, isTrue);
    expect(field().controller.text, 'sample input');
  });
}
