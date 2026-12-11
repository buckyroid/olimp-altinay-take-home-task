import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_colors.dart';
import 'features/login/bloc/login_bloc.dart';
import 'features/login/data/login_repository.dart';
import 'features/login/data/login_service.dart';
import 'features/login/data/secure_token_storage.dart';
import 'features/login/presentation/login_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.createClient = http.Client.new});

  final http.Client Function() createClient;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<LoginRepository>(
      create: (_) => LoginRepository(
        LoginService(createClient()),
        const SecureTokenStorage(),
      ),
      dispose: (repository) => repository.close(),
      child: BlocProvider(
        create: (context) => LoginBloc(context.read<LoginRepository>()),
        child: MaterialApp(
          title: AppStrings.appTitle,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: AppColors.themeSeed),
          ),
          home: const LoginScreen(),
        ),
      ),
    );
  }
}
