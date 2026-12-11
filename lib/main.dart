import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_colors.dart';
import 'features/auth/data/auth_interceptor.dart';
import 'features/auth/data/secure_token_storage.dart';
import 'features/login/bloc/login_bloc.dart';
import 'features/login/data/login_repository.dart';
import 'features/login/data/login_service.dart';
import 'features/login/presentation/login_screen.dart';

void main() => runApp(const OlimpTaskAltinayApp());

class OlimpTaskAltinayApp extends StatelessWidget {
  const OlimpTaskAltinayApp({
    super.key,
    this.createClient = createApiClient,
    this.tokenStorage = const SecureTokenStorage(),
  });

  final Dio Function() createClient;
  final SecureTokenStorage tokenStorage;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<Dio>(
          create: (_) => createClient(),
          dispose: (client) => client.close(),
        ),
        RepositoryProvider<LoginRepository>(
          create: (context) =>
              LoginRepository(LoginService(context.read<Dio>()), tokenStorage),
          dispose: (repository) => repository.dispose(),
        ),
        BlocProvider<LoginBloc>(
          lazy: false,
          create: (context) {
            final dio = context.read<Dio>();
            final repository = context.read<LoginRepository>();
            final bloc = LoginBloc(repository);
            dio.interceptors.add(
              AuthInterceptor(
                dio,
                repository,
                onSessionExpired: () {
                  if (!bloc.isClosed) bloc.add(const SessionExpired());
                },
              ),
            );
            return bloc;
          },
        ),
      ],
      child: MaterialApp(
        title: AppStrings.appTitle,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.themeSeed),
        ),
        home: const LoginScreen(),
      ),
    );
  }
}
