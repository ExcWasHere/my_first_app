import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Pola nilai yang tidak boleh muncul apa adanya di log.
final _bearerPattern = RegExp(
  r'Bearer\s+[A-Za-z0-9._~+/=-]+',
  caseSensitive: false,
);
final _emailPattern = RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}');
final _keyValuePattern = RegExp(
  r'\b(access_token|refresh_token|token|api[_-]?key|apikey|secret|password|authorization)\b'
  r'\s*[=:]\s*[^\s,;]+',
  caseSensitive: false,
);
final _longOpaquePattern = RegExp(r'\b[A-Za-z0-9_\-]{24,}\b');

/// Menyamarkan nilai sensitif pada pesan log.
///
/// Dipakai sebelum menulis log agar token, email, dan kunci API tidak pernah
/// masuk ke logcat, Crashlytics, atau laporan bug.
String redactSensitive(String message) {
  var result = message.replaceAll(_bearerPattern, 'Bearer <redacted>');
  result = result.replaceAll(_emailPattern, '<email>');
  result = result.replaceAllMapped(
    _keyValuePattern,
    (m) => '${m[1]}=<redacted>',
  );
  result = result.replaceAll(_longOpaquePattern, '<redacted>');
  return result;
}

/// Log debug yang aman: hanya aktif pada build debug dan selalu diredaksi.
///
/// `debugPrint` biasa tetap menulis pada build release bila dipanggil tanpa
/// penjaga; fungsi ini menutup jalur tersebut.
void safeLog(String event, {String name = 'app'}) {
  if (!kDebugMode) return;
  developer.log(redactSensitive(event), name: name);
}
