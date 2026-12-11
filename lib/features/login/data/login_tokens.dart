import 'package:json_annotation/json_annotation.dart';

part 'login_tokens.g.dart';

@JsonSerializable(anyMap: true)
class LoginTokens {
  const LoginTokens({required this.accessToken, required this.refreshToken});

  @JsonKey(fromJson: _readToken)
  final String accessToken;
  @JsonKey(fromJson: _readToken)
  final String refreshToken;

  factory LoginTokens.fromJson(Object? json) {
    if (json is Map) return _$LoginTokensFromJson(json);
    throw const FormatException('Invalid token pair');
  }

  Map<String, dynamic> toJson() => _$LoginTokensToJson(this);

  static String _readToken(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value;
    throw const FormatException('Invalid token pair');
  }
}
