import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import 'checkin_models.dart';

/// M1 API calls (backend: app/modules/questionnaire/router.py).
class CheckinApi {
  const CheckinApi(this._api);

  final ApiClient _api;

  static const _base = '/api/v1/checkins';

  static Map<String, dynamic> _map(dynamic data) =>
      Map<String, dynamic>.from(data as Map);

  /// Read-only: not started / draft / submitted.
  Future<TodayStatus> today() async =>
      TodayStatus.fromJson(_map(await _api.get('$_base/today')));

  /// Creates today's check-in (10 questions) or resumes the unfinished one.
  Future<Checkin> startToday() async =>
      Checkin.fromJson(_map(await _api.post('$_base/today')));

  /// "Take it again": a NEW attempt with a new set of 10 (or the open one).
  Future<Checkin> startAgain() async =>
      Checkin.fromJson(_map(await _api.post('$_base/today/again')));

  /// Every finished attempt, newest first.
  Future<List<HistoryItem>> history() async => [
    for (final h in await _api.get('$_base/history') as List)
      HistoryItem.fromJson(_map(h)),
  ];

  Future<void> saveAnswer({
    required String assessmentId,
    required String questionId,
    required int option,
    required QuestionLanguage shownLanguage,
    String? writtenText,
  }) => _api.put(
    '$_base/$assessmentId/answers/$questionId',
    body: {
      'option': option,
      'shown_language': shownLanguage.apiCode,
      'written_text': ?writtenText,
    },
  );

  /// Safety check first, then a suggested option for the student's own words.
  Future<OptionSuggestion> suggest(
    String assessmentId,
    String questionId,
    String text,
  ) async => OptionSuggestion.fromJson(
    _map(
      await _api.post(
        '$_base/$assessmentId/answers/$questionId/suggest',
        body: {'text': text},
      ),
    ),
  );

  Future<QuestionnaireResult> submit(String assessmentId) async =>
      QuestionnaireResult.fromJson(
        _map(await _api.post('$_base/$assessmentId/submit')),
      );

  /// Today's diary for the review screen, or null (M2's API, read-only here).
  Future<TodayDiaryPreview?> todayDiary() async {
    final data = _map(await _api.get('/api/v1/diary'));
    final entry = data['entry'];
    return entry == null ? null : TodayDiaryPreview.fromJson(_map(entry));
  }

  /// The combined result (Q + diary + habits → level) with its saved SHAP
  /// explanation. The first call creates it; later calls return it unchanged.
  Future<CombinedResult> combinedResult(String assessmentId) async =>
      CombinedResult.fromJson(
        _map(await _api.post('$_base/$assessmentId/result')),
      );

  Future<QuestionnaireResult> questionnaire(String assessmentId) async =>
      QuestionnaireResult.fromJson(
        _map(await _api.get('$_base/$assessmentId/questionnaire')),
      );
}

final checkinApiProvider = Provider<CheckinApi>(
  (ref) => CheckinApi(ref.watch(apiClientProvider)),
);
