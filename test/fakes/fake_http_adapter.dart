import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:olimp_2_interview/core/constants/api_endpoints.dart';

Dio fakeDio(Future<ResponseBody> Function(RequestOptions) respond) =>
    Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl))
      ..httpClientAdapter = _FakeHttpAdapter(respond);

ResponseBody jsonResponse(String body, int statusCode) =>
    ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}
