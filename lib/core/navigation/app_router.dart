import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../features/login/bloc/login_bloc.dart';
import '../../features/login/presentation/login_screen.dart';
import '../../features/products/bloc/product_detail_bloc.dart';
import '../../features/products/bloc/product_list_bloc.dart';
import '../../features/products/data/product_service.dart';
import '../../features/products/presentation/product_detail_screen.dart';
import '../../features/products/presentation/product_list_screen.dart';

RootStackRouter createAppRouter(GetIt dependencies) {
  const loginRoute = 'Login';
  const catalogRoute = 'Catalog';
  const detailRoute = 'ProductDetail';

  return RootStackRouter.build(
    routes: [
      NamedRouteDef(
        name: 'Session',
        path: '/',
        builder: (_, _) => BlocBuilder<LoginBloc, LoginState>(
          buildWhen: (previous, current) =>
              previous.hasSession != current.hasSession,
          builder: (_, state) => AutoRouter.declarative(
            routes: (_) => [
              NamedRoute(state.hasSession ? catalogRoute : loginRoute),
            ],
          ),
        ),
        children: [
          NamedRouteDef(
            name: loginRoute,
            path: 'login',
            initial: true,
            builder: (_, _) => const LoginScreen(),
          ),
          NamedRouteDef(
            name: catalogRoute,
            path: 'products',
            builder: (_, _) => BlocProvider(
              create: (_) =>
                  dependencies<ProductListBloc>()
                    ..add(const ProductsRefreshRequested()),
              child: const AutoRouter(),
            ),
            children: [
              NamedRouteDef(
                name: 'ProductList',
                path: '',
                initial: true,
                builder: (_, _) => BlocBuilder<LoginBloc, LoginState>(
                  builder: (context, state) => ProductListScreen(
                    onOpenProduct: (id) => context.router.push(
                      NamedRoute(detailRoute, params: {'id': id}),
                    ),
                    onSignOut: () =>
                        context.read<LoginBloc>().add(const LogoutRequested()),
                    signingOut: state == LoginState.signingOut,
                    signOutFailed: state == LoginState.signOutFailure,
                  ),
                ),
              ),
              NamedRouteDef(
                name: detailRoute,
                path: ':id',
                builder: (context, route) => BlocProvider(
                  create: (_) => ProductDetailBloc(
                    dependencies<ProductService>(),
                    route.params.getInt('id'),
                    context.read<ProductListBloc>().deleteProduct,
                  )..add(const ProductDetailRequested()),
                  child: const ProductDetailScreen(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
