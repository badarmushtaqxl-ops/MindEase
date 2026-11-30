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
