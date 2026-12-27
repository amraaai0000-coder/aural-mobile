import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/role_model.dart';
import '../models/voice_model.dart';
import '../services/roleplay_service.dart';
import '../services/voice_catalog_service.dart';

/// Roles and voices from the API, with the bundled snapshot as fallback.
class CatalogRepository {
  CatalogRepository(this._voiceService, this._roleService);

  final VoiceCatalogService _voiceService;
  final RoleplayService _roleService;

  List<VoiceModel>? _voices;
  List<RoleModel>? _roles;

  Future<List<VoiceModel>> voices() async {
    if (_voices != null) return _voices!;
    try {
      final fetched = await _voiceService.fetchVoices();
      if (fetched.isNotEmpty) return _voices = fetched;
    } on ApiException {
      // Not cached, so the next call tries the server again.
    }
    return AppConstants.fallbackVoices;
  }

  Future<String> previewUrl(String voiceId) =>
      _voiceService.previewUrl(voiceId);

  Future<List<RoleModel>> roles() async {
    if (_roles != null) return _roles!;
    try {
      final fetched = await _roleService.fetchRoles();
      if (fetched.isNotEmpty) return _roles = fetched;
    } on ApiException {
      // Same as above.
    }
    return AppConstants.fallbackRoles;
  }

  String voiceName(String id) {
    for (final voice in _voices ?? AppConstants.fallbackVoices) {
      if (voice.id == id) return voice.displayName;
    }
    return voiceDisplayNameFromId(id);
  }
}

/// "sanchita +2 voices", "ritu +1 voice".
String roleVoiceLabel(RoleModel role) {
  final name = role.defaultVoiceId.split('_').first.toLowerCase();
  final extra = role.extraVoiceCount;
  if (extra == 0) return name;
  return '$name +$extra ${extra == 1 ? 'voice' : 'voices'}';
}
