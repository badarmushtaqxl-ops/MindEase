import 'auth_service.dart';

/// DEV ONLY ([AppConfig.devFakeLogin]): a fixed token for the dev student.
/// The backend checks it like any login token — there is no bypass.
class DevTokenSource implements TokenSource {
  const DevTokenSource(this.token);

  final String token;

  @override
  String? get accessToken => token;

  @override
  Future<bool> refresh() async => false;

  @override
  Future<void> signOut() async {}
}

/// DEV ONLY: there is no login screen in fake-login mode, so these actions
/// do nothing (log out is hidden too).
class DevAuthGateway implements AuthGateway {
  const DevAuthGateway();

  @override
  String? get email => null;

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async => false;

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> signOut() async {}
}
