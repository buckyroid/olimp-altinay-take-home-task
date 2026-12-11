import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:olimp_2_interview/core/di/dependencies.dart';
import 'package:olimp_2_interview/features/auth/data/auth_interceptor.dart';
import 'package:olimp_2_interview/features/login/bloc/login_bloc.dart';
import 'package:olimp_2_interview/features/login/data/i_login_repository.dart';
import 'package:olimp_2_interview/features/login/data/login_repository.dart';
import 'package:olimp_2_interview/features/products/bloc/product_list_bloc.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Shares one authenticated client and session, and creates fresh list BLoCs',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final dependencies = configureDependencies();
      final login = dependencies<LoginBloc>();
      addTearDown(() async {
        await dependencies.reset();
        expect(login.isClosed, isTrue);
      });
      await expectLater(login.stream, emits(LoginState.signedOut));

      expect(dependencies<LoginBloc>(), same(login));
      expect(
        dependencies<ILoginRepository>(),
        same(dependencies<LoginRepository>()),
      );
      final dio = dependencies<Dio>();
      expect(dependencies<Dio>(), same(dio));
      expect(dio.interceptors.whereType<AuthInterceptor>(), hasLength(1));

      final firstList = dependencies<ProductListBloc>();
      final secondList = dependencies<ProductListBloc>();
      addTearDown(firstList.close);
      addTearDown(secondList.close);
      expect(firstList, isNot(same(secondList)));
    },
  );
}
