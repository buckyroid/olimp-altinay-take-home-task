class LoginTokens {
  const LoginTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

  factory LoginTokens.fromJson(Object? json) {
    if (json
        case {
          'accessToken': final String access,
          'refreshToken': final String refresh,
        }
        when access.trim().isNotEmpty && refresh.trim().isNotEmpty) {
      return LoginTokens(accessToken: access, refreshToken: refresh);
    }
    throw const FormatException('Invalid token pair');
  }

  Map<String, String> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };
}
