/// Konfigurasi yang diberikan saat build, bukan ditanam di kode.
///
/// Jalankan dengan:
/// ```
/// flutter run --dart-define=API_BASE_URL=https://staging.example.ac.id
/// flutter build apk --release --dart-define=API_BASE_URL=https://api.example.ac.id
/// ```
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://example-campus-api.test',
  );

  /// Base URL harus HTTPS; nilai HTTP ditolak agar tidak ada cleartext.
  static bool get hasSecureApiBaseUrl => apiBaseUrl.startsWith('https://');
}
