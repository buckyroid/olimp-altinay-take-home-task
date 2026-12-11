import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../auth/data/login_tokens.dart';
import 'models/login_request.dart';
import 'models/refresh_token_request.dart';

part 'login_service.g.dart';

@RestApi()
@lazySingleton
abstract class LoginService {
  @factoryMethod
  factory LoginService(Dio dio) = _LoginService;

  @POST(ApiEndpoints.login)
  @Extra({requiresAuthKey: false})
  Future<LoginTokens> signIn(@Body() LoginRequest request);

  @POST(ApiEndpoints.refresh)
  @Extra({requiresAuthKey: false})
  Future<LoginTokens> refresh(
    @Body() RefreshTokenRequest request, {
    @CancelRequest() required CancelToken cancelToken,
  });
}
