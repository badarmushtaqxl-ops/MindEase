/// M10 admin portal (Flutter Web, lib/main_admin.dart). Public entry file.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/network/network_banner.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/theme/app_theme.dart';
import 'admin_routes.dart';
import 'state/admin_providers.dart';

export 'admin_paths.dart' show AdminPaths;
export 'state/admin_providers.dart'
    show adminSessionProvider, imagePickerProvider, openedByEmailLinkProvider;

/// The whole admin web app. English UI (the admin portal is staff-only),
/// the same green-and-cream theme as the phone app.
class AdminPortalApp extends ConsumerStatefulWidget {
  const AdminPortalApp({super.key, this.useGoogleFonts = true, this.initial});

  /// Off in tests (no font download).
  final bool useGoogleFonts;

  /// Start page (tests).
  final String? initial;

  @override
  ConsumerState<AdminPortalApp> createState() => _AdminPortalAppState();
}

class _AdminPortalAppState extends ConsumerState<AdminPortalApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final session = ref.read(adminSessionProvider);
    _router = buildAdminRouter(session, initial: widget.initial);
    // A saved session must still belong to an admin.
    Future.microtask(session.start);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MindEase Admin',
      debugShowCheckedModeBanner: false,
      theme: adminTheme(useGoogleFonts: widget.useGoogleFonts),
      routerConfig: _router,
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (_, child) => NetworkBanner(child: child!),
    );
  }
}

/// The app's theme, with buttons sized to their label (on a phone they fill
/// the width; in tables, dialogs and toolbars they must not).
ThemeData adminTheme({bool useGoogleFonts = true}) {
  final base = AppTheme.light(useGoogleFonts: useGoogleFonts);
  const size = WidgetStatePropertyAll(Size(64, 44));
  return base.copyWith(
    scaffoldBackgroundColor: AdminTokens.light.canvas,
    extensions: [...base.extensions.values, AdminTokens.light],
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style!.copyWith(minimumSize: size),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style!.copyWith(minimumSize: size),
    ),
  );
}
