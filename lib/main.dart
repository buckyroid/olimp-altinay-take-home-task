import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'core/di/dependencies.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/app_colors.dart';
import 'features/login/bloc/login_bloc.dart';

void main() => runApp(const OlimpTaskAltinayApp());

class OlimpTaskAltinayApp extends StatefulWidget {
  const OlimpTaskAltinayApp({
    super.key,
    this.createDependencies = configureDependencies,
  });

  final GetIt Function() createDependencies;

  @override
  State<OlimpTaskAltinayApp> createState() => _OlimpTaskAltinayAppState();
}

class _OlimpTaskAltinayAppState extends State<OlimpTaskAltinayApp> {
  late final GetIt _dependencies = widget.createDependencies();
  late final RootStackRouter _router = createAppRouter(_dependencies);

  @override
  void dispose() {
    _router.dispose();
    unawaited(_dependencies.reset());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LoginBloc>.value(
      value: _dependencies<LoginBloc>(),
      child: MaterialApp.router(
        routerConfig: _router.config(),
        title: AppStrings.appTitle,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.themeSeed),
        ),
      ),
    );
  }
}
