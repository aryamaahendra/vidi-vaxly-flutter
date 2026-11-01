import '../../../../shared/models/user.dart';

export '../../../../shared/models/user.dart';

/// Request payload for signing in with email and password.
class SignInEmailRequest {
  const SignInEmailRequest({required this.email, required this.password});

  final String email;
  final String password;

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

/// Response payload from `/api/auth/sign-in/email`.
class SignInResponse {
  const SignInResponse({required this.token, required this.user});

  factory SignInResponse.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'token': final String token,
        'user': final Map<String, dynamic> userJson,
      } =>
        SignInResponse(token: token, user: CurrentUser.fromJson(userJson)),
      _ => throw const FormatException('Failed to parse SignInResponse'),
    };
  }

  final String token;
  final CurrentUser user;

  Map<String, dynamic> toJson() => {'token': token, 'user': user.toJson()};
}

/// Server health response payload from `/api/health`.
class HealthResponse {
  const HealthResponse({
    required this.status,
    required this.timestamp,
    required this.uptime,
  });

  factory HealthResponse.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'status': final String status,
        'timestamp': final String timestamp,
        'uptime': final num uptime,
      } =>
        HealthResponse(
          status: status,
          timestamp: DateTime.parse(timestamp),
          uptime: uptime.toDouble(),
        ),
      _ => throw const FormatException('Failed to parse HealthResponse'),
    };
  }

  final String status;
  final DateTime timestamp;
  final double uptime;

  Map<String, dynamic> toJson() => {
    'status': status,
    'timestamp': timestamp.toIso8601String(),
    'uptime': uptime,
  };
}
