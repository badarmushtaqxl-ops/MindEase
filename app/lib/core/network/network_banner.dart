import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../l10n/app_localizations.dart';
import '../motion/motion.dart';
import '../theme/app_colors.dart';
import 'network_status.dart';

/// The words for an error, for a student: "no internet" and "server not
/// reachable" are told apart; other errors keep the backend's own message.
String apiErrorText(AppLocalizations l10n, Object error) {
  if (error is! ApiException) return l10n.commonError;
  return switch (error.code) {
    ApiException.offline => l10n.netOfflineBody,
    ApiException.network => l10n.netServerDownBody,
    ApiException.timeout => l10n.netTimeout,
    _ => error.message,
  };
}

/// A calm strip at the top of every screen while the app cannot reach
/// MindEase: "No internet connection" or "Cannot reach MindEase right now",
/// with "Try again". It hides itself when things work again, after a short
/// "Back online". Put it in MaterialApp.builder (inside Localizations).
class NetworkBanner extends ConsumerStatefulWidget {
  const NetworkBanner({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NetworkBanner> createState() => _NetworkBannerState();
}

class _NetworkBannerState extends ConsumerState<NetworkBanner> {
  static const backOnlineFor = Duration(seconds: 2);

  bool _backOnline = false;
  bool _checking = false;
  Timer? _hide;

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  Future<void> _retry() async {
    setState(() => _checking = true);
    await ref.read(networkStatusProvider.notifier).check();
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(networkStatusProvider, (before, now) {
      if (now == NetworkStatus.online && before != NetworkStatus.online) {
        setState(() => _backOnline = true);
        _hide?.cancel();
        _hide = Timer(backOnlineFor, () {
          if (mounted) setState(() => _backOnline = false);
        });
      } else if (now != NetworkStatus.online) {
        _hide?.cancel();
        if (_backOnline) setState(() => _backOnline = false);
      }
    });
    final status = ref.watch(networkStatusProvider);
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final show =
        l10n != null && (status != NetworkStatus.online || _backOnline);
    final media = MediaQuery.of(context);

    Widget? strip;
    if (show) {
      final offline = status == NetworkStatus.offline;
      final good = status == NetworkStatus.online;
      strip = Material(
        key: ValueKey('net-$status'),
        color: good ? AppColors.bgGreen : AppColors.redBg,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, media.padding.top + 8, 8, 8),
          child: Row(
            children: [
              Icon(
                good
                    ? Icons.wifi_rounded
                    : offline
                    ? Icons.wifi_off_rounded
                    : Icons.cloud_off_rounded,
                size: 20,
                color: good ? AppColors.teal : AppColors.redText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  good
                      ? l10n.netBackOnline
                      : offline
                      ? l10n.netOfflineBanner
                      : l10n.netServerDownBanner,
                  key: const Key('network-banner-text'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: good ? AppColors.tealDark : AppColors.redText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!good)
                TextButton(
                  key: const Key('network-banner-retry'),
                  onPressed: _checking ? null : _retry,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.redText,
                    minimumSize: const Size(48, 40),
                  ),
                  child: Text(l10n.commonRetry),
                )
              else
                const SizedBox(height: 40),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        AnimatedSize(
          duration: Motion.of(context, Motion.medium),
          curve: Motion.move,
          alignment: Alignment.topCenter,
          child: Semantics(
            liveRegion: true,
            container: true,
            child: strip ?? const SizedBox(width: double.infinity),
          ),
        ),
        Expanded(
          // Same tree either way, so the screens below keep their state.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: show,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
