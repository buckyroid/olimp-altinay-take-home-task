import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:olimp_2_interview/core/di/dependencies.dart';
import 'package:olimp_2_interview/core/network/api_client.dart';
import 'package:olimp_2_interview/features/auth/data/secure_token_storage.dart';
import 'package:olimp_2_interview/main.dart';

OlimpTaskAltinayApp buildTestApp({
  Dio Function() createClient = createApiClient,
  SecureTokenStorage tokenStorage = const SecureTokenStorage(),
}) {
  return OlimpTaskAltinayApp(
    createDependencies: () {
      final container = GetIt.asNewInstance()
        ..registerSingleton<Dio>(createClient(), dispose: disposeClient)
        ..registerSingleton<SecureTokenStorage>(tokenStorage);
      return configureDependencies(
        container: container,
        environment: Environment.test,
      );
    },
  );
}
