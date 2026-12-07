import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';

/// Has this phone seen the intro screen? (Stored on the phone only.)
class IntroSeenController extends Notifier<bool> {
  static const prefsKey = 'mindease_intro_seen_v1';

  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).getBool(prefsKey) ?? false;

  void markSeen() {
    state = true;
    unawaited(ref.read(sharedPreferencesProvider).setBool(prefsKey, true));
  }
}

final introSeenProvider = NotifierProvider<IntroSeenController, bool>(
  IntroSeenController.new,
);
