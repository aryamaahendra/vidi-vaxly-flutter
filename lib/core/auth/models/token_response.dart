/// Data model representing the JSON response from login and refresh endpoints.
class TokenResponse {
  const TokenResponse({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

  /// Parse the JSON response received from authentication endpoints.
  factory TokenResponse.fromJson(Map<String, dynamic> json) {
    return TokenResponse(
      accessToken:
          (json['access_token'] ?? json['accessToken'] ?? '') as String,
      refreshToken:
          (json['refresh_token'] ?? json['refreshToken'] ?? '') as String,
    );
  }
}
