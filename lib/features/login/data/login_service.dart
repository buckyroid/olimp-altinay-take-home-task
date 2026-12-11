import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import 'i_login_repository.dart';
import 'login_tokens.dart';

class LoginService {
  LoginService(this._client);

  final http.Client _client;

  Future<LoginTokens> signIn({
    required String username,
    required String password,
  }) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            ApiEndpoints.login,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'username': username, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));
    } on http.ClientException {
      throw LoginException.network;
    } on TimeoutException {
      throw LoginException.network;
    }

    if (response.statusCode == 400 || response.statusCode == 401) {
      throw LoginException.invalidCredentials;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LoginException.service;
    }

    try {
      return LoginTokens.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } on FormatException {
      throw LoginException.service;
    }
  }

  void close() => _client.close();
}
