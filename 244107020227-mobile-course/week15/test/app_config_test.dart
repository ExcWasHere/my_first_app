import 'package:flutter_test/flutter_test.dart';
import 'package:week10/core/config/app_config.dart';

/// SEC-005: base URL API datang dari konfigurasi build dan wajib HTTPS.
void main() {
  test('base URL memakai HTTPS', () {
    expect(AppConfig.apiBaseUrl, startsWith('https://'));
    expect(AppConfig.hasSecureApiBaseUrl, isTrue);
  });

  test('base URL tidak berakhir dengan garis miring', () {
    expect(AppConfig.apiBaseUrl.endsWith('/'), isFalse);
  });

  test('base URL tidak memuat nilai rahasia', () {
    final lower = AppConfig.apiBaseUrl.toLowerCase();
    for (final fragment in ['token', 'key=', 'secret', 'password']) {
      expect(lower, isNot(contains(fragment)));
    }
  });
}
