import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'sensitive_data.dart';
import 'telemetry.dart';
import 'telemetry_event.dart';

/// Implementasi produksi: Firebase Analytics + Crashlytics.
class FirebaseTelemetry implements Telemetry {
  FirebaseTelemetry({
    FirebaseAnalytics? analytics,
    FirebaseCrashlytics? crashlytics,
  }) : _analytics = analytics ?? FirebaseAnalytics.instance,
       _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;

  @override
  Future<void> logEvent(TelemetryEvent event) {
    return _analytics.logEvent(
      name: event.name,
      parameters: sanitizeTelemetryParameters(event.parameters),
    );
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
  }) {
    return _crashlytics.recordError(error, stack, fatal: fatal, reason: reason);
  }
}
