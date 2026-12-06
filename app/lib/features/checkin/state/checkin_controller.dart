import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  }) => CheckinSession(
    checkin: checkin,
    index: index ?? this.index,
    answers: answers ?? this.answers,
    saving: saving ?? this.saving,
    saveFailures: saveFailures ?? this.saveFailures,
  );
}

/// Today's check-in. Each answer is sent at once (PUT …/answers/{qid}), so
/// closing the app loses nothing; opening it again resumes the same 10
/// questions with the saved answers.
class CheckinController extends AsyncNotifier<CheckinSession> {
  /// Saves run one after another, so the backend gets taps in tap order.
  Future<void> _queue = Future.value();

  /// Last option the backend confirmed per question (to undo a failed save).
  final _confirmed = <String, int>{};

  /// Tap counter per question: only the latest tap updates the screen.
  final _taps = <String, int>{};

  @override
  Future<CheckinSession> build() async {
    _queue = Future.value();
    _confirmed.clear();
    _taps.clear();
    final checkin = await ref.read(checkinApiProvider).startToday();
    _confirmed.addAll(checkin.answers);
    // Resumed check-in: show the student's own words again.
    ref.invalidate(writtenDraftsProvider);
    for (final e in checkin.written.entries) {
      ref
          .read(writtenDraftsProvider.notifier)
          .update(
            e.key,
            (d) => d.copyWith(open: true, text: e.value, saved: true),
          );
    }
    final firstOpen = checkin.questions.indexWhere(
      (q) => !checkin.answers.containsKey(q.id),
    );
    return CheckinSession(
      checkin: checkin,
      index: firstOpen < 0 ? checkin.questions.length - 1 : firstOpen,
      answers: {...checkin.answers},
    );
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

    final api = ref.read(checkinApiProvider);
    final assessmentId = s.checkin.assessmentId;
    _queue = _queue.then((_) async {
      var ok = true;
      try {
        await api.saveAnswer(
          assessmentId: assessmentId,
          questionId: questionId,
          option: option,
          shownLanguage: shownIn,
          writtenText: writtenText,
        );
        _confirmed[questionId] = option;
      } catch (_) {
        ok = false;
      }
      if (!ref.mounted || _taps[questionId] != tap) return;
      _update((s) {
        final answers = {...s.answers};
        if (!ok) {
          final back = _confirmed[questionId];
          back == null
              ? answers.remove(questionId)
              : answers[questionId] = back;
        }
        return s.copyWith(
          answers: answers,
          saving: {...s.saving}..remove(questionId),
          saveFailures: ok ? s.saveFailures : s.saveFailures + 1,
        );
      });
    });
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
    await _queue;
    final s = _session;
    if (s == null || !s.allAnswered) {
      throw StateError('not all questions are answered');
    }
    return ref.read(checkinApiProvider).submit(s.checkin.assessmentId);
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

/// The combined result (made once by the backend, then read back unchanged).
final combinedResultProvider = FutureProvider.autoDispose
    .family<CombinedResult, String>(
      (ref, assessmentId) =>
          ref.watch(checkinApiProvider).combinedResult(assessmentId),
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
