import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../login/data/login_repository.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(
    this._dio,
    this._repository, {
    required this.onSessionExpired,
  });

  final Dio _dio;
  final LoginRepository _repository;
  final void Function() onSessionExpired;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final uri = options.uri;
    final base = Uri.parse(_dio.options.baseUrl);
    if (uri.scheme != base.scheme ||
        uri.host != base.host ||
        uri.port != base.port ||
        uri.userInfo.isNotEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          message: 'Invalid authenticated API origin.',
        ),
      );
      return;
    }

    options.followRedirects = false;
    if (options.extra[requiresAuthKey] == false) {
      handler.next(options);
      return;
    }
    // A replay already carries the new access token and the original cancellation.
    if (options.cancelToken is _RequestToken) {
      handler.next(options);
      return;
    }

    try {
      final access = await _repository.currentSession();
      if (access == null) {
        handler.reject(
          DioException(requestOptions: options, message: 'Sign-in required.'),
        );
        return;
      }
      options.headers['Authorization'] = 'Bearer ${access.token}';
      options.cancelToken = _RequestToken(access, options);
      handler.next(options);
    } on Exception catch (error, stack) {
      handler.reject(
        DioException(requestOptions: options, error: error, stackTrace: stack),
      );
    }
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final token = response.requestOptions.cancelToken;
    if (token is _RequestToken) token.detach();
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final token = request.cancelToken;
    if (token is! _RequestToken) {
      handler.next(err);
      return;
    }

    try {
      if (err.response?.statusCode != 401) {
        handler.next(err);
        return;
      }
      final retriedWith = token.retriedWith;
      if (retriedWith == null) {
        final renewed = await _repository.refreshAfterUnauthorized(
          token.access,
        );
        if (token.isCancelled) throw token.cancelError!;
        if (renewed != null) {
          token.retriedWith = renewed;
          final retry = request.copyWith(
            headers: {
              ...request.headers,
              'Authorization': 'Bearer ${renewed.token}',
            },
          );
          handler.resolve(await _dio.fetch<dynamic>(retry));
          return;
        }
      }
      // Deliver this 401 even as expiring the session cancels other requests.
      token.detach();
      await _repository.expire(retriedWith ?? token.access, onSessionExpired);
      handler.next(err);
    } on DioException catch (failure) {
      handler.next(failure);
    } on Exception catch (failure, stack) {
      handler.next(
        DioException(
          requestOptions: request,
          error: failure,
          stackTrace: stack,
        ),
      );
    } finally {
      token.detach();
    }
  }
}

/// Cancels this request when the caller cancels it or its login session ends.
class _RequestToken extends CancelToken {
  _RequestToken(this.access, RequestOptions options) {
    requestOptions = options;
    for (final source in [access.cancelToken, ?options.cancelToken]) {
      if (source.isCancelled) {
        cancel(source.cancelError?.error);
        break;
      }
      _subscriptions.add(
        source.whenCancel.asStream().listen((error) {
          if (!isCancelled) cancel(error.error);
        }),
      );
    }
  }

  final SessionAccess access;
  SessionAccess? retriedWith;
  final _subscriptions = <StreamSubscription<DioException>>[];

  void detach() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }
}
