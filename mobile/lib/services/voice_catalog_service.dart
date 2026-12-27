import '../core/api_client.dart';
import '../models/voice_model.dart';

class VoiceCatalogService {
  VoiceCatalogService(this._api);

  final ApiClient _api;

  Future<List<VoiceModel>> fetchVoices() async {
    final response = await _api.getJson('/api/voices');
    final list =
        response is Map<String, dynamic> ? response['voices'] : response;
    if (list is! List) {
      throw const ApiException(message: 'Unexpected voices response.');
    }
    return [
      for (final item in list)
        if (item is Map<String, dynamic>) VoiceModel.fromJson(item),
    ];
  }
}
