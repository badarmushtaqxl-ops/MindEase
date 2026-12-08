import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';

/// Can the app reach MindEase right now?
///   online      — yes (or nothing has failed yet)
///   offline     — the phone / browser has no network at all
///   serverDown  — there is a network, but the MindEase server does not answer
enum NetworkStatus { online, offline, serverDown }

/// What the status needs from the outside world (a fake in tests).
abstract class NetworkProbe {
  /// true = some network (Wi-Fi, mobile data, ethernet). Never errors.
  Stream<bool> get networkChanges;

  Future<bool> hasNetwork();

  /// GET /health answers in time.
  Future<bool> serverUp();
}

/// connectivity_plus for the network, our /health for the server. Errors
/// (e.g. no plugin in a test) count as "online": never block for nothing.
class RealNetworkProbe implements NetworkProbe {
  RealNetworkProbe({Connectivity? connectivity, Dio? dio})
    : _connectivity = connectivity ?? Connectivity(),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: const Duration(seconds: 4),
              receiveTimeout: const Duration(seconds: 4),
            ),
          );

  final Connectivity _connectivity;
  final Dio _dio;

  static bool _any(List<ConnectivityResult> r) =>
      r.any((c) => c != ConnectivityResult.none);

  @override
  Stream<bool> get networkChanges =>
      _connectivity.onConnectivityChanged.map(_any).handleError((Object _) {});

  @override
  Future<bool> hasNetwork() async {
    try {
      return _any(await _connectivity.checkConnectivity());
    } catch (_) {
      return true;
    }
  }

  @override
  Future<bool> serverUp() async {
    try {
      final r = await _dio.get<dynamic>('/health');
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

final networkProbeProvider = Provider<NetworkProbe>(
  (ref) => RealNetworkProbe(),
);

/// The app-wide network status. The banner shows it; the API client reports
/// every request's outcome to it and refuses to start a request while the
/// device is offline (a clear message at once instead of a 10 s wait).
class NetworkStatusController extends Notifier<NetworkStatus> {
  /// While offline / server down: ask the server again this often.
  static const retryEvery = Duration(seconds: 10);

  Timer? _retry;
  StreamSubscription<bool>? _sub;

  @override
  NetworkStatus build() {
    final probe = ref.watch(networkProbeProvider);
    _sub = probe.networkChanges.listen(_onNetwork);
    ref.onDispose(() {
      _sub?.cancel();
      _retry?.cancel();
    });
    // The first answer comes later; until then assume all is well.
    unawaited(
      probe.hasNetwork().then((has) {
        if (ref.mounted && !has) _set(NetworkStatus.offline);
      }),
    );
    return NetworkStatus.online;
  }

  NetworkProbe get _probe => ref.read(networkProbeProvider);

  void _set(NetworkStatus s) {
    if (state == s) return;
    state = s;
    if (s == NetworkStatus.online) {
      _retry?.cancel();
      _retry = null;
    } else {
      _retry ??= Timer.periodic(retryEvery, (_) => unawaited(check()));
    }
  }

  void _onNetwork(bool has) {
    if (!has) return _set(NetworkStatus.offline);
    // Back on a network: is our server there too?
    if (state != NetworkStatus.online) unawaited(check());
  }

  /// "Retry": asks the network and the server again.
  Future<NetworkStatus> check() async {
    if (!await _probe.hasNetwork()) {
      if (ref.mounted) _set(NetworkStatus.offline);
    } else if (await _probe.serverUp()) {
      if (ref.mounted) _set(NetworkStatus.online);
    } else {
      if (ref.mounted) _set(NetworkStatus.serverDown);
    }
    return state;
  }

  /// A request reached the server (any answer, even an error answer).
  void reportReached() => _set(NetworkStatus.online);

  /// A request could not reach the server: offline, or the server is down.
  void reportUnreachable() {
    unawaited(
      _probe.hasNetwork().then((has) {
        if (!ref.mounted) return;
        _set(has ? NetworkStatus.serverDown : NetworkStatus.offline);
      }),
    );
  }

  @visibleForTesting
  void setForTest(NetworkStatus s) => _set(s);
}

final networkStatusProvider =
    NotifierProvider<NetworkStatusController, NetworkStatus>(
      NetworkStatusController.new,
    );
