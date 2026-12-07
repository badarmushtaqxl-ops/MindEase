import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import 'explanation_models.dart';

class ExplanationApi {
  const ExplanationApi(this._api);

  final ApiClient _api;

  Future<Explanation> get(String resultId) async => Explanation.fromJson(
    Map<String, dynamic>.from(
      await _api.get('/api/v1/results/$resultId/explanation') as Map,
    ),
  );
}

final explanationApiProvider = Provider<ExplanationApi>(
  (ref) => ExplanationApi(ref.watch(apiClientProvider)),
);

final explanationProvider = FutureProvider.autoDispose
    .family<Explanation, String>(
      (ref, resultId) => ref.watch(explanationApiProvider).get(resultId),
    );
