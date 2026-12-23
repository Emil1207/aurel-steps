import 'package:flutter/services.dart';
import 'models.dart';

/// Native Android bridge for:
/// - Persisting state in SharedPreferences (shared with Home Screen Widgets)
/// - Updating native Small (2x2) & Medium (4x2) Home Screen Widgets
/// - Pinning widgets directly from inside the app (Android 8+)
/// - Listening to hardware TYPE_STEP_COUNTER sensor
class AurelNativeBridge {
  static const MethodChannel _channel = MethodChannel('com.aurel.steps/native');
  static const EventChannel _sensorStream = EventChannel('com.aurel.steps/sensor');

  static Future<String?> loadStateJson() async {
    try {
      return await _channel.invokeMethod<String>('loadState');
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveAndSyncWidgets(AurelState state) async {
    final m = state.metricsFor(state.steps);
    try {
      await _channel.invokeMethod<void>('syncState', {
        'json': state.toJsonString(),
        'steps': state.steps,
        'goal': state.goal,
        'pct': m.pctRaw,
        'distance': '${m.distance} ${m.distUnit}',
        'energy': '${formatNumber(m.energy)} ${m.energyUnit}',
        'activeMin': '${m.activeMin} min',
        'streak': '${state.streakDays}d',
        'accentHex': state.finish.accentHex,
        'brightHex': state.finish.brightHex,
        'deepHex': state.finish.deepHex,
        'widgetTheme': state.widgetTheme,
      });
    } catch (_) {}
  }

  static Future<bool> pinWidget(String kind) async {
    try {
      final result = await _channel.invokeMethod<bool>('pinWidget', {'kind': kind});
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestActivityPermission() async {
    try {
      final granted = await _channel.invokeMethod<bool>('requestActivityPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> hasStepSensor() async {
    try {
      final has = await _channel.invokeMethod<bool>('hasStepSensor');
      return has ?? false;
    } catch (_) {
      return false;
    }
  }

  static Stream<int> stepDeltaStream() {
    return _sensorStream
        .receiveBroadcastStream()
        .where((event) => event is int)
        .map((event) => event as int);
  }
}
