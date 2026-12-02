import 'telemetry_event.dart';

/// Kontrak telemetri agar logika event dapat diuji tanpa Firebase/device.
abstract interface class Telemetry {
  Future<void> logEvent(TelemetryEvent event);

  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
  });
}
