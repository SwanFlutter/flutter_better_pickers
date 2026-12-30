import 'package:flutter/foundation.dart';

/// Configuration class for MediaManager performance settings.
///
/// As of media_manager 1.0.x, isolate/threading is managed internally by the
/// plugin (queries run at the SQLite/PHFetchOptions level), so these controls
/// are retained only for backward-compatible API and act as no-ops.
class MediaManagerConfig {
  static bool _isolatesEnabled = false;

  /// Kept for backward compatibility. Isolate usage is now handled internally
  /// by media_manager, so this only records the flag.
  static void configurePerformance({bool useIsolates = true}) {
    _isolatesEnabled = useIsolates;
    debugPrint(
      '🏃 Isolates flag set to ${useIsolates ? 'enabled' : 'disabled'} '
      '(managed internally by media_manager)',
    );
  }

  /// Check if isolates are currently enabled
  static bool get isolatesEnabled => _isolatesEnabled;

  /// Toggle isolates on/off
  static void toggleIsolates() {
    configurePerformance(useIsolates: !_isolatesEnabled);
  }

  /// Kept for backward compatibility. No isolate resources to dispose anymore.
  static void cleanup() {
    debugPrint('🧹 Nothing to clean up (managed internally by media_manager)');
  }
}
