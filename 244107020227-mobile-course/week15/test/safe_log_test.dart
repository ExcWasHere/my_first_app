import 'package:flutter_test/flutter_test.dart';
import 'package:week10/core/logging/safe_log.dart';

/// SEC-004: pesan log tidak boleh membawa token, email, atau kunci API.
void main() {
  group('redactSensitive', () {
    test('menyamarkan bearer token', () {
      final out = redactSensitive(
        'Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.payload.signature',
      );
      expect(out, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(out, contains('<redacted>'));
    });

    test('menyamarkan email', () {
      final out = redactSensitive('login gagal untuk mahasiswa@polinema.ac.id');
      expect(out, isNot(contains('mahasiswa@polinema.ac.id')));
      expect(out, contains('<email>'));
    });

    test('menyamarkan pasangan kunci dan nilai', () {
      final out = redactSensitive('api_key=gsk_live_rahasia_sekali');
      expect(out, isNot(contains('gsk_live_rahasia_sekali')));
      expect(out, contains('api_key=<redacted>'));
    });

    test('menyamarkan token panjang tanpa label', () {
      final out = redactSensitive(
        'token diterima: dGhpc0lzQVRva2VuVmVyeUxvbmdJbmRlZWQ',
      );
      expect(out, isNot(contains('dGhpc0lzQVRva2VuVmVyeUxvbmdJbmRlZWQ')));
    });

    test('pesan tanpa data sensitif dibiarkan', () {
      expect(
        redactSensitive('PUSH POST /devices berhasil'),
        'PUSH POST /devices berhasil',
      );
    });

    test('pesan dengan panjang token saja tetap terbaca', () {
      expect(
        redactSensitive('PUSH token diterima (152 karakter)'),
        'PUSH token diterima (152 karakter)',
      );
    });
  });

  test('safeLog tidak melempar pada build debug', () {
    expect(() => safeLog('halo', name: 'app.test'), returnsNormally);
  });
}
