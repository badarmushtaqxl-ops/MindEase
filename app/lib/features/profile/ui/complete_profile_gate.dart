import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/me.dart';
import '../../../core/providers.dart';
import '../data/profile_api.dart';
import 'edit_profile_sheet.dart';

/// Asks a student ONCE (per account, on this phone) to complete the profile
/// when age or department is missing (accounts made before 2026-12-09).
/// "Skip for now" is remembered; Profile → Edit stays available.
class CompleteProfileGate extends ConsumerStatefulWidget {
  const CompleteProfileGate({super.key, required this.child});

  final Widget child;

  static String prefsKey(String userId) => 'mindease_profile_asked_$userId';

  @override
  ConsumerState<CompleteProfileGate> createState() =>
      _CompleteProfileGateState();
}

class _CompleteProfileGateState extends ConsumerState<CompleteProfileGate> {
  bool _asked = false;

  Future<void> _maybeAsk() async {
    if (_asked) return;
    final me = ref.read(meProvider).value;
    if (me == null || !me.isStudent) return;
    _asked = true; // once per app start, even while the profile loads
    final prefs = ref.read(sharedPreferencesProvider);
    final key = CompleteProfileGate.prefsKey(me.id);
    if (prefs.getBool(key) ?? false) return;
    final StudentProfile profile;
    try {
      profile = await ref.read(profileProvider.future);
    } catch (_) {
      return; // offline or server down: ask at the next app start
    }
    if (profile.complete || !mounted) return;
    unawaited(prefs.setBool(key, true));
    await showEditProfileSheet(context, profile, completing: true);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(meProvider, (_, next) {
      if (next.hasValue) unawaited(_maybeAsk());
    });
    if (!_asked && ref.read(meProvider).hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAsk());
    }
    return widget.child;
  }
}
