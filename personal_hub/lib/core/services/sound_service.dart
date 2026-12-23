import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:personal_hub/core/utils/id_helpers.dart';

class PickedSound {
  const PickedSound({required this.uri, required this.label});

  final String? uri;
  final String label;
}

/// Wrapper for the native Android RingtoneManager picker and MediaPlayer preview.
/// Also exposes pure [channelIdFor] mapping for notification channels.
class SoundService {
  SoundService();

  static const MethodChannel _channel =
      MethodChannel('com.savan.personal_hub/sound');

  /// Pure deterministic channel ID derived from (kind, soundUri).
  /// Android notification channels bind sound permanently at creation,
  /// so changing sound requires a distinct channel ID.
  static String channelIdFor(String kind, String? soundUri) {
    final normalized = (soundUri == null || soundUri.trim().isEmpty)
        ? 'default'
        : IdHelpers.deterministicHex(soundUri.trim(), length: 12);
    return 'ph_${kind}_$normalized';
  }

  Future<PickedSound?> pickSound({
    required String kind,
    String? currentUri,
  }) async {
    if (kIsWeb) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'pickSound',
        {'kind': kind, 'currentUri': currentUri},
      );
      if (raw == null) return null;
      return PickedSound(
        uri: raw['uri'] as String?,
        label: (raw['title'] as String?) ?? 'System default',
      );
    } catch (_) {
      return null;
    }
  }

  Future<PickedSound> getDefaultSound(String kind) async {
    if (kIsWeb) return const PickedSound(uri: null, label: 'System default');
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getDefaultSound',
        {'kind': kind},
      );
      return PickedSound(
        uri: raw?['uri'] as String?,
        label: (raw?['title'] as String?) ?? 'System default',
      );
    } catch (_) {
      return const PickedSound(uri: null, label: 'System default');
    }
  }

  Future<void> previewSound({required String kind, String? uri}) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>(
        'previewSound',
        {'kind': kind, 'uri': uri},
      );
    } catch (_) {}
  }

  Future<void> stopPreview() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('stopPreview');
    } catch (_) {}
  }

  /// Attempts to copy a content:// URI to an app-private local file so `alarm`
  /// can play it. Returns null when unavailable (caller falls back to bundled wav).
  Future<String?> cacheAlarmSound({
    required String? uri,
    required String cacheKey,
  }) async {
    if (kIsWeb || uri == null || uri.isEmpty) return null;
    try {
      return await _channel.invokeMethod<String>(
        'cacheAlarmSound',
        {'uri': uri, 'cacheKey': cacheKey},
      );
    } catch (_) {
      return null;
    }
  }
}
