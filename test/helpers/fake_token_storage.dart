import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/shared/models/user.dart';

/// In-memory fake for TokenStorage avoiding FlutterSecureStorage platform channels in tests.
class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage({String? token, String? accessToken, String? refreshToken})
    : token = token ?? accessToken;

  String? token;
  CurrentUser? userSnapshot;
  String? get accessToken => token;
  set accessToken(String? val) => token = val;
  String? get refreshToken => null;
  set refreshToken(String? _) {}
  @override
  Future<void> saveToken(String token) async {
    this.token = token;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> clearToken() async {
    token = null;
  }

  @override
  Future<bool> hasToken() async {
    return token != null && token!.isNotEmpty;
  }

  @override
  Future<void> saveUserSnapshot(CurrentUser user) async {
    userSnapshot = user;
  }

  @override
  Future<CurrentUser?> getUserSnapshot() async => userSnapshot;

  @override
  Future<void> clearUserSnapshot() async {
    userSnapshot = null;
  }
}
