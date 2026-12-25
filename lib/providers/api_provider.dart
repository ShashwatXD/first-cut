import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../api/api_client.dart';
import '../api/backend/backend_service.dart';
import '../api/llm/llm_repo.dart';
import '../api/llm/llm_service.dart';
import '../config/app_config.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiClient(client);
});

final llmRepoProvider = Provider<LlmRepo>(
  (ref) => LlmRepo(
    LlmService(ref.watch(apiClientProvider)),
    model: AppConfig.instance.geminiModel,
    smallModel: AppConfig.instance.geminiSmallModel,
  ),
);

final backendServiceProvider = Provider<BackendService>(
  (ref) => BackendService(
    ref.watch(apiClientProvider),
    baseUrl: AppConfig.instance.backendUrl,
  ),
);
