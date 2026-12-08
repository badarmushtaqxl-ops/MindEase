import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/drafts/draft_store.dart';
import '../../../core/network/network_status.dart';
import '../data/checkin_api.dart';
import '../data/checkin_models.dart';
import 'written_draft.dart';

/// Everything the question and review screens show.
class CheckinSession {
  const CheckinSession({
    required this.checkin,
    required this.index,
    required this.answers,
    this.saving = const {},
    this.saveFailures = 0,
    this.waiting = const {},
  });

  final Checkin checkin;

  /// The question on screen (0–9).
  final int index;

  /// question id → option 1–5 as shown (saved, or being saved).
  final Map<String, int> answers;

  /// Question ids whose latest tap is still on its way to the backend.
  final Set<String> saving;

  /// Goes up each time a save failed — the screen shows a message.
  final int saveFailures;

  /// Answers kept on the phone because the server could not be reached.
  /// They count as answered and are sent again when the network is back
  /// (and before submitting).
  final Set<String> waiting;

  int get total => checkin.questions.length;
  CheckinQuestion get current => checkin.questions[index];
  bool get isFirst => index == 0;
  bool get isLast => index == total - 1;
  bool get allAnswered =>
      checkin.questions.every((q) => answers.containsKey(q.id));
  bool get isSaving => saving.isNotEmpty;

  CheckinSession copyWith({
    int? index,
    Map<String, int>? answers,
    Set<String>? saving,
    int? saveFailures,
    Set<String>? waiting,
  }) => CheckinSession(
    checkin: checkin,
    index: index ?? this.index,
    answers: answers ?? this.answers,
    saving: saving ?? this.saving,
    saveFailures: saveFailures ?? this.saveFailures,
    waiting: waiting ?? this.waiting,
  );
}

/// One answer the server has not got yet.
class _Unsent {
  const _Unsent(this.option, this.language, this.written);

  final int option;
  final QuestionLanguage language;
  final String? written;

  Map<String, Object?> toJson() => {
    'o': option,
    'l': language.apiCode,
    if (written != null) 'w': written,
  };

  static _Unsent? fromJson(Object? j) {
    if (j is! Map || j['o'] is! int) return null;
    return _Unsent(
      j['o'] as int,
      QuestionLanguage.fromApi(j['l'] as String?),
      j['w'] as String?,
    );
  }
}

/// Today's check-in. Each answer is sent at once (PUT …/answers/{qid}), so
/// closing the app loses nothing; opening it again resumes the same 10
/// questions with the saved answers. Without internet an answer is kept on
/// the phone (draft) and sent when the network is back; written answers that
/// were not sent yet are kept the same way.
class CheckinController extends AsyncNotifier<CheckinSession> {
  /// How long typing must pause before a written answer is kept on the phone.
  static const keepAfter = Duration(milliseconds: 600);

  static String draftKey(String assessmentId) => 'checkin.$assessmentId';

  /// Saves run one after another, so the backend gets taps in tap order.
  Future<void> _queue = Future.value();

  /// Last option the backend confirmed per question (to undo a failed save).
  final _confirmed = <String, int>{};

  /// Tap counter per question: only the latest tap updates the screen.
  final _taps = <String, int>{};

  /// Answers the server has not got yet (kept on the phone too).
  final _unsent = <String, _Unsent>{};

  Timer? _keepTimer;

  DraftStore get _drafts => ref.read(draftStoreProvider);

  @override
  Future<CheckinSession> build() async {
    _queue = Future.value();
    _confirmed.clear();
    _taps.clear();
    _unsent.clear();
    ref.onDispose(() => _keepTimer?.cancel());
    final checkin = await ref.read(checkinApiProvider).startToday();
    _confirmed.addAll(checkin.answers);
    // Resumed check-in: show the student's own words again.
    ref.invalidate(writtenDraftsProvider);
    final written = ref.read(writtenDraftsProvider.notifier);
    for (final e in checkin.written.entries) {
      written.update(
        e.key,
        (d) => d.copyWith(open: true, text: e.value, saved: true),
      );
    }
    // What was kept on the phone last time (no internet then).
    final answers = {...checkin.answers};
    final ids = {for (final q in checkin.questions) q.id};
    final draft = await _readDraft(checkin.assessmentId);
    for (final MapEntry(:key, :value) in draft.unsent.entries) {
      if (!ids.contains(key)) continue;
      _unsent[key] = value;
      answers[key] = value.option;
    }
    for (final MapEntry(:key, :value) in draft.written.entries) {
      if (!ids.contains(key) || value.trim().isEmpty) continue;
      if (checkin.written[key] == value) continue;
      written.update(key, (d) => d.copyWith(open: true, text: value));
    }
    ref.listen(writtenDraftsProvider, (_, _) => _keepSoon());
    ref.listen(networkStatusProvider, (_, now) {
      if (now == NetworkStatus.online) unawaited(sendWaiting());
    });

    final firstOpen = checkin.questions.indexWhere(
      (q) => !answers.containsKey(q.id),
    );
    return CheckinSession(
      checkin: checkin,
      index: firstOpen < 0 ? checkin.questions.length - 1 : firstOpen,
      answers: answers,
      waiting: {..._unsent.keys},
    );
  }

  Future<({Map<String, _Unsent> unsent, Map<String, String> written})>
  _readDraft(String assessmentId) async {
    final unsent = <String, _Unsent>{};
    final written = <String, String>{};
    try {
      final raw = await _drafts.read(draftKey(assessmentId));
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        for (final e in (j['answers'] as Map? ?? const {}).entries) {
          final u = _Unsent.fromJson(e.value);
          if (u != null) unsent['${e.key}'] = u;
        }
        for (final e in (j['written'] as Map? ?? const {}).entries) {
          if (e.value is String) written['${e.key}'] = e.value as String;
        }
      }
    } catch (_) {
      // A broken draft is simply forgotten.
    }
    return (unsent: unsent, written: written);
  }

  void _keepSoon() {
    _keepTimer?.cancel();
    _keepTimer = Timer(keepAfter, () => unawaited(_keep()));
  }

  /// Writes what the server has not got yet to the phone (or deletes the
  /// draft when there is nothing left).
  Future<void> _keep() async {
    final s = _session;
    if (s == null || !ref.mounted) return;
    final written = <String, String>{
      for (final e in ref.read(writtenDraftsProvider).entries)
        if (e.value.hasText && !e.value.saved) e.key: e.value.text,
    };
    final key = draftKey(s.checkin.assessmentId);
    if (_unsent.isEmpty && written.isEmpty) {
      await _drafts.remove(key);
    } else {
      await _drafts.write(
        key,
        jsonEncode({
          'answers': {for (final e in _unsent.entries) e.key: e.value.toJson()},
          'written': written,
        }),
      );
    }
  }

  CheckinSession? get _session => state.value;

  void _update(CheckinSession Function(CheckinSession s) change) {
    final s = _session;
    if (s != null && ref.mounted) state = AsyncData(change(s));
  }

  /// Show [option] at once and save it in the background.
  /// [writtenText]: the student's own words, when they wrote instead of
  /// tapping (only the confirmed [option] is scored).
  Future<void> answer(
    String questionId,
    int option,
    QuestionLanguage shownIn, {
    String? writtenText,
  }) {
    final s = _session;
    if (s == null) return Future.value();
    final tap = (_taps[questionId] ?? 0) + 1;
    _taps[questionId] = tap;
    _update(
      (s) => s.copyWith(
        answers: {...s.answers, questionId: option},
        saving: {...s.saving, questionId},
      ),
    );

    final unsent = _Unsent(option, shownIn, writtenText);
    _queue = _queue.then(
      (_) => _send(s.checkin.assessmentId, questionId, unsent, tap),
    );
    return _queue;
  }

  /// Sends one answer. No internet / server down → the answer stays on
  /// screen and on the phone, to be sent later. Any other refusal → the
  /// screen goes back to the last saved answer and says so.
  Future<void> _send(
    String assessmentId,
    String questionId,
    _Unsent u,
    int tap,
  ) async {
    var outcome = 'ok';
    try {
      await ref
          .read(checkinApiProvider)
          .saveAnswer(
            assessmentId: assessmentId,
            questionId: questionId,
            option: u.option,
            shownLanguage: u.language,
            writtenText: u.written,
          );
      _confirmed[questionId] = u.option;
      if (_taps[questionId] == tap) _unsent.remove(questionId);
    } on ApiException catch (e) {
      outcome = e.isNetwork ? 'kept' : 'refused';
    } catch (_) {
      outcome = 'refused';
    }
    if (!ref.mounted) return;
    if (_taps[questionId] != tap) return;
    if (outcome == 'kept') _unsent[questionId] = u;
    if (outcome == 'refused') _unsent.remove(questionId);
    _update((s) {
      final answers = {...s.answers};
      if (outcome == 'refused') {
        final back = _confirmed[questionId];
        back == null ? answers.remove(questionId) : answers[questionId] = back;
      }
      return s.copyWith(
        answers: answers,
        saving: {...s.saving}..remove(questionId),
        waiting: {..._unsent.keys},
        saveFailures: outcome == 'refused' ? s.saveFailures + 1 : null,
      );
    });
    await _keep();
  }

  /// Sends the answers kept on the phone (the network is back, or Submit).
  Future<void> sendWaiting() {
    final s = _session;
    if (s == null || _unsent.isEmpty) return _queue;
    final id = s.checkin.assessmentId;
    for (final MapEntry(:key, :value) in {..._unsent}.entries) {
      final tap = _taps.putIfAbsent(key, () => 0);
      _queue = _queue.then((_) => _send(id, key, value, tap));
    }
    return _queue;
  }

  void goTo(int index) =>
      _update((s) => s.copyWith(index: index.clamp(0, s.total - 1)));

  void next() =>
      _update((s) => s.copyWith(index: (s.index + 1).clamp(0, s.total - 1)));

  void back() =>
      _update((s) => s.copyWith(index: (s.index - 1).clamp(0, s.total - 1)));

  /// Waits for answers still being saved, then submits. Throws the backend's
  /// ApiException on failure (the screen shows its message).
  Future<QuestionnaireResult> submit() async {
    await sendWaiting();
    final s = _session;
    if (s == null || !s.allAnswered) {
      throw StateError('not all questions are answered');
    }
    if (_unsent.isNotEmpty) {
      // Still no connection: the answers stay kept; say why.
      throw const ApiException(
        code: ApiException.offline,
        message: 'No internet connection. Please connect and try again.',
      );
    }
    final result = await ref
        .read(checkinApiProvider)
        .submit(s.checkin.assessmentId);
    _keepTimer?.cancel();
    await _drafts.remove(draftKey(s.checkin.assessmentId));
    return result;
  }
}

/// Not auto-disposed: the question and review screens share it. The start
/// screen invalidates it before opening the questions (fresh from the backend).
final checkinControllerProvider =
    AsyncNotifierProvider<CheckinController, CheckinSession>(
      CheckinController.new,
    );

final todayDiaryPreviewProvider =
    FutureProvider.autoDispose<TodayDiaryPreview?>(
      (ref) => ref.watch(checkinApiProvider).todayDiary(),
    );

final todayStatusProvider = FutureProvider.autoDispose<TodayStatus>(
  (ref) => ref.watch(checkinApiProvider).today(),
);

final checkinHistoryProvider = FutureProvider.autoDispose<List<HistoryItem>>(
  (ref) => ref.watch(checkinApiProvider).history(),
);

final questionnaireResultProvider = FutureProvider.autoDispose
    .family<QuestionnaireResult, String>(
      (ref, assessmentId) =>
          ref.watch(checkinApiProvider).questionnaire(assessmentId),
    );
