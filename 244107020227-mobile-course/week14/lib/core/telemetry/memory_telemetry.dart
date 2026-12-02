import 'telemetry.dart';
import 'telemetry_event.dart';

/// Error yang tercatat di [MemoryTelemetry] untuk keperluan verifikasi.
class RecordedTelemetryError {
  const RecordedTelemetryError({
    required this.error,
    required this.stack,
    required this.fatal,
    this.reason,
  });

  final Object error;
  final StackTrace stack;
  final bool fatal;
  final String? reason;

  @override
  String toString() {
    final level = fatal ? 'FATAL' : 'NON-FATAL';
    final suffix = reason == null ? '' : ' (reason: $reason)';
    return '$level ${error.runtimeType}: $error$suffix';
  }
}

/// Sink telemetri untuk test/script; tidak menghubungi Firebase.
class MemoryTelemetry implements Telemetry {
  final events = <TelemetryEvent>[];
  final errors = <RecordedTelemetryError>[];

  @override
  Future<void> logEvent(TelemetryEvent event) async {
    events.add(event);
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
  }) async {
    errors.add(
      RecordedTelemetryError(
        error: error,
        stack: stack,
        fatal: fatal,
        reason: reason,
      ),
    );
  }
}
