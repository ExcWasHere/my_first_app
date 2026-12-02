import 'sensitive_data.dart';

/// Nama event Firebase Analytics: 1-40 karakter, diawali huruf, lalu huruf,
/// angka, atau garis bawah.
final _eventNamePattern = RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,39}$');

/// Event telemetri yang sudah disanitasi sebelum dikirim ke layanan monitoring.
class TelemetryEvent {
  TelemetryEvent(String name, [Map<String, Object?> parameters = const {}])
    : name = _validName(name),
      parameters = sanitizeTelemetryParameters(parameters);

  /// Event contoh dari jobsheet: aksi pengguna mengirim masukan beta.
  /// Tidak memuat isi masukan, email, token, atau pengenal pribadi.
  factory TelemetryEvent.betaFeedback({required String screenName}) {
    return TelemetryEvent('beta_feedback_sent', {'screen_name': screenName});
  }

  final String name;
  final Map<String, Object> parameters;

  static String _validName(String value) {
    if (!_eventNamePattern.hasMatch(value)) {
      throw ArgumentError.value(
        value,
        'name',
        'Nama event harus 1-40 karakter, diawali huruf, dan hanya berisi '
            'huruf, angka, atau garis bawah.',
      );
    }
    return value;
  }

  @override
  String toString() => '$name($parameters)';
}
