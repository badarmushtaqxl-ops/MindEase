import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/network/network_banner.dart';
import 'package:mindease/core/network/network_status.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/core/widgets/state_views.dart';

import 'support/fake_api_client.dart';

/// The network and the server, as the test says.
class FakeProbe implements NetworkProbe {
  bool network = true;
  bool server = true;
  final changes = StreamController<bool>.broadcast();

  @override
  Stream<bool> get networkChanges => changes.stream;

  @override
  Future<bool> hasNetwork() async => network;

  @override
  Future<bool> serverUp() async => server;
}

/// Every request fails as [type] (no answer) or answers with [status].
class FailingAdapter implements HttpClientAdapter {
  FailingAdapter({this.type, this.status});

  final DioExceptionType? type;
  final int? status;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (type != null) throw DioException(requestOptions: options, type: type!);
    return ResponseBody.fromString(
      '{"error":{"code":"x","message":"Nope."}}',
      status!,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient client(
  FailingAdapter adapter, {
  bool offline = false,
  List<String>? log,
}) => ApiClient(
  baseUrl: 'http://test',
  tokens: const FixedToken('t'),
  dio: Dio()..httpClientAdapter = adapter,
  isOffline: () => offline,
  onReached: () => log?.add('reached'),
  onUnreachable: () => log?.add('unreachable'),
);

ProviderContainer containerWith(FakeProbe probe) {
  final c = ProviderContainer(
    overrides: [networkProbeProvider.overrideWithValue(probe)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('API client', () {
    test('offline: fails at once with a clear code, nothing is sent', () async {
      final adapter = FailingAdapter(status: 200);
      final api = client(adapter, offline: true);
      await expectLater(
        api.get('/api/v1/me'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'offline')),
      );
      expect(adapter.calls, 0);
    });

    test('no answer → "unreachable" is reported', () async {
      final log = <String>[];
      final api = client(
        FailingAdapter(type: DioExceptionType.connectionError),
        log: log,
      );
      await expectLater(
        api.get('/x'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'network_error'),
        ),
      );
      expect(log, ['unreachable']);
    });

    test('an error answer still means the server was reached', () async {
      final log = <String>[];
      final api = client(FailingAdapter(status: 422), log: log);
      await expectLater(api.get('/x'), throwsA(isA<ApiException>()));
      expect(log, ['reached']);
    });

    test('a slow answer is a timeout with its own code', () async {
      final api = client(FailingAdapter(type: DioExceptionType.receiveTimeout));
      await expectLater(
        api.get('/x'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'timeout')),
      );
    });
  });

  group('network status', () {
    test('no network → offline; network but no server → server down', () async {
      final probe = FakeProbe()..network = false;
      final c = containerWith(probe);
      final net = c.read(networkStatusProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(networkStatusProvider), NetworkStatus.offline);

      probe
        ..network = true
        ..server = false;
      expect(await net.check(), NetworkStatus.serverDown);

      probe.server = true;
      expect(await net.check(), NetworkStatus.online);
    });

    test('request reports move the status', () async {
      final probe = FakeProbe();
      final c = containerWith(probe);
      final net = c.read(networkStatusProvider.notifier);
      net.reportUnreachable();
      await Future<void>.delayed(Duration.zero);
      expect(c.read(networkStatusProvider), NetworkStatus.serverDown);
      net.reportReached();
      expect(c.read(networkStatusProvider), NetworkStatus.online);

      probe.network = false;
      net.reportUnreachable();
      await Future<void>.delayed(Duration.zero);
      expect(c.read(networkStatusProvider), NetworkStatus.offline);
    });

    test('losing and getting back the network', () async {
      final probe = FakeProbe();
      final c = containerWith(probe);
      c.read(networkStatusProvider);
      probe.changes.add(false);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(networkStatusProvider), NetworkStatus.offline);
      probe.changes.add(true);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(networkStatusProvider), NetworkStatus.online);
    });
  });

  group('messages', () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    test('no internet and server down are told apart', () {
      expect(
        apiErrorText(l10n, const ApiException(code: 'offline', message: 'x')),
        startsWith('No internet connection.'),
      );
      expect(
        apiErrorText(
          l10n,
          const ApiException(code: 'network_error', message: 'x'),
        ),
        startsWith('You are online, but the MindEase server'),
      );
      expect(
        apiErrorText(l10n, const ApiException(code: 'timeout', message: 'x')),
        l10n.netTimeout,
      );
      expect(
        apiErrorText(
          l10n,
          const ApiException(code: 'slot_taken', message: 'Taken.'),
        ),
        'Taken.',
      );
      expect(apiErrorText(l10n, StateError('x')), l10n.commonError);
    });

    test('Urdu and Roman Urdu have their own words', () {
      final ur = lookupAppLocalizations(const Locale('ur'));
      final roman = lookupAppLocalizations(
        const Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn'),
      );
      expect(ur.netOfflineBanner, isNot(l10n.netOfflineBanner));
      expect(roman.netOfflineBanner, 'Internet connection nahin hai');
    });
  });

  group('banner and error view', () {
    Future<ProviderContainer> pumpBanner(
      WidgetTester tester,
      FakeProbe probe, {
      Widget body = const Text('page'),
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [networkProbeProvider.overrideWithValue(probe)],
          child: MaterialApp(
            theme: AppTheme.light(useGoogleFonts: false),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (_, child) => NetworkBanner(child: child!),
            home: Scaffold(body: body),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.text('page')));
    }

    testWidgets('shows while offline, Retry checks, then "Back online" hides', (
      tester,
    ) async {
      final probe = FakeProbe();
      final c = await pumpBanner(tester, probe);
      expect(find.byKey(const Key('network-banner-text')), findsNothing);

      probe.network = false;
      probe.changes.add(false);
      await tester.pumpAndSettle();
      expect(find.text('No internet connection'), findsOneWidget);

      // Network back but our server is not.
      probe
        ..network = true
        ..server = false;
      await tester.tap(find.byKey(const Key('network-banner-retry')));
      await tester.pumpAndSettle();
      expect(find.text('Cannot reach MindEase right now'), findsOneWidget);

      probe.server = true;
      await tester.tap(find.byKey(const Key('network-banner-retry')));
      await tester.pumpAndSettle();
      expect(c.read(networkStatusProvider), NetworkStatus.online);
      expect(find.text('Back online'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('network-banner-text')), findsNothing);
      expect(find.text('page'), findsOneWidget);
    });

    testWidgets('the page below keeps its state while the banner comes', (
      tester,
    ) async {
      final probe = FakeProbe();
      final field = TextEditingController();
      addTearDown(field.dispose);
      await pumpBanner(
        tester,
        probe,
        body: Column(
          children: [
            const Text('page'),
            TextField(key: const Key('f'), controller: field),
          ],
        ),
      );
      await tester.enterText(find.byKey(const Key('f')), 'my words');
      probe.changes.add(false);
      await tester.pumpAndSettle();
      expect(find.text('No internet connection'), findsOneWidget);
      expect(find.text('my words'), findsOneWidget);
    });

    testWidgets('error view: offline words and a working Retry', (
      tester,
    ) async {
      var retried = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ErrorView(
              error: const ApiException(code: 'offline', message: 'x'),
              onRetry: () => retried++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
      expect(find.textContaining('No internet connection.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('error-view-retry')));
      expect(retried, 1);
    });
  });
}
