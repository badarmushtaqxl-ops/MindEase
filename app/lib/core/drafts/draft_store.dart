import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// What the student typed but the server has not got yet (no internet, server
/// down): check-in answers, written answers and the diary text. Kept on the
/// phone only, in secure storage (diary words are private, CLAUDE.md rule 17),
/// restored when the screen opens again and deleted once saved or at log out.
abstract class DraftStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);

  /// Every draft (log out).
  Future<void> clearAll();
}

/// Secure storage, with memory as a fallback when the storage is not there
/// (web without it, tests): a draft is then kept until the app closes.
class SecureDraftStore implements DraftStore {
  SecureDraftStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const prefix = 'mindease_draft.';
  final FlutterSecureStorage _storage;
  final _memory = <String, String>{};
  bool _broken = false;

  /// Storage that does not answer in time counts as missing: a draft must
  /// never hold a screen up.
  static const answerWithin = Duration(seconds: 2);

  Future<T?> _try<T>(Future<T> Function() op) async {
    if (_broken) return null;
    try {
      return await op().timeout(answerWithin);
    } catch (_) {
      _broken = true;
      return null;
    }
  }

  @override
  Future<String?> read(String key) async =>
      _memory[key] ??
      await _try<String?>(() => _storage.read(key: prefix + key));

  @override
  Future<void> write(String key, String value) async {
    _memory[key] = value;
    await _try(() => _storage.write(key: prefix + key, value: value));
  }

  @override
  Future<void> remove(String key) async {
    _memory.remove(key);
    await _try(() => _storage.delete(key: prefix + key));
  }

  @override
  Future<void> clearAll() async {
    _memory.clear();
    final all = await _try(_storage.readAll) ?? const {};
    for (final k in all.keys.where((k) => k.startsWith(prefix))) {
      await _try(() => _storage.delete(key: k));
    }
  }
}

/// Memory only (tests).
class MemoryDraftStore implements DraftStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);

  @override
  Future<void> clearAll() async => values.clear();
}

final draftStoreProvider = Provider<DraftStore>((ref) => SecureDraftStore());
