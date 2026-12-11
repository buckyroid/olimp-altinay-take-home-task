import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../../features/auth/data/auth_interceptor.dart';
import '../../features/auth/data/secure_token_storage.dart';
import '../../features/login/bloc/login_bloc.dart';
import '../../features/login/data/i_login_repository.dart';
import '../../features/login/data/login_repository.dart';
import '../network/api_client.dart';
import 'dependencies.config.dart';

@InjectableInit()
GetIt configureDependencies({
  GetIt? container,
  String environment = Environment.prod,
}) {
  final dependencies = container ?? GetIt.asNewInstance();
  dependencies.init(environment: environment);
  final dio = dependencies<Dio>();
  final login = dependencies<LoginBloc>();
  dio.interceptors.add(
    AuthInterceptor(
      dio,
      dependencies<LoginRepository>(),
      onSessionExpired: () {
        if (!login.isClosed) login.add(const SessionExpired());
      },
    ),
  );
  return dependencies;
}

@module
abstract class AppModule {
  @prod
  @LazySingleton(dispose: disposeClient)
  Dio get client => createApiClient();

  @prod
  @lazySingleton
  SecureTokenStorage get storage => const SecureTokenStorage();

  ILoginRepository loginRepository(LoginRepository repository) => repository;
}

void disposeClient(Dio client) => client.close();
