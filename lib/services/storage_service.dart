import 'package:flutter/services.dart';

class StorageService {
  StorageService._();

  static const MethodChannel _channel = MethodChannel('com.fintrack.app/storage');
  static const String _stateKey = 'fintrack_state_v1';

  static String? _memoryFallback;

  static Future<String?> loadState() async {
    try {
      final raw = await _channel.invokeMethod<String>('read', {'key': _stateKey});
      if (raw != null && raw.isNotEmpty) {
        _memoryFallback = raw;
        return raw;
      }
    } catch (_) {
      // Fallback for unit/widget tests or non-Android hosts
    }
    return _memoryFallback;
  }

  static Future<void> saveState(String json) async {
    _memoryFallback = json;
    try {
      await _channel.invokeMethod<bool>('write', {
        'key': _stateKey,
        'value': json,
      });
    } catch (_) {
      // Gracefully keep in-memory copy when platform channel is unavailable
    }
  }

  static Future<void> clearState() async {
    _memoryFallback = null;
    try {
      await _channel.invokeMethod<bool>('remove', {'key': _stateKey});
    } catch (_) {
      // Ignore in test environments
    }
  }
}
