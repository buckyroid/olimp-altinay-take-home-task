import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';

Dio createApiClient() {
  const timeout = Duration(seconds: 15);
  return Dio(
    BaseOptions(
      baseUrl: ApiEndpoints.baseUrl,
      connectTimeout: timeout,
      sendTimeout: timeout,
      receiveTimeout: timeout,
      followRedirects: false,
      headers: {'Accept': Headers.jsonContentType},
    ),
  );
}
