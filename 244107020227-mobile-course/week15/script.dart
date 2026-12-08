// Verifikasi telemetri beta tanpa device dan tanpa Firebase.
//
// Jalankan dari folder `week14`:
//   dart run script.dart
//
// Script ini hanya memakai bagian telemetri yang murni Dart (tanpa plugin
// Flutter), jadi bisa dijalankan di mesin tanpa emulator/perangkat.
// Keluar dengan kode 1 bila ada pemeriksaan yang gagal.

import 'dart:convert';
import 'dart:io';

import 'package:week10/core/telemetry/memory_telemetry.dart';
import 'package:week10/core/telemetry/sensitive_data.dart';
import 'package:week10/core/telemetry/telemetry_event.dart';

var _checks = 0;
var _failed = 0;

void _expect(String label, bool condition, {Object? detail}) {
  _checks++;
  if (condition) {
    stdout.writeln('  PASS  $label');
    return;
  }
  _failed++;
  stdout.writeln('  FAIL  $label${detail == null ? '' : ' -> $detail'}');
}

Future<void> main() async {
  stdout.writeln('== 1. Sanitasi parameter telemetri ==');
  final raw = <String, Object?>{
    'screen_name': 'home',
    'fcm_token': 'fcm-abcdefghijklmnop',
    'api_key': 'gsk_live_rahasia',
    'user_email': 'mahasiswa@polinema.ac.id',
    'authorization': 'Bearer eyJhbGciOi',
    'user_id': '244107020227',
    'duration_ms': 128,
    'ok': true,
    'empty': null,
    'long_note': 'x' * 150,
  };
  final cleaned = sanitizeTelemetryParameters(raw);
  stdout.writeln('  masuk : ${jsonEncode(raw.keys.toList())}');
  stdout.writeln('  keluar: ${jsonEncode(cleaned.keys.toList())}');

  _expect('screen_name dipertahankan', cleaned['screen_name'] == 'home');
  for (final key in [
    'fcm_token',
    'api_key',
    'user_email',
    'authorization',
    'user_id',
  ]) {
    _expect('$key dibuang', !cleaned.containsKey(key));
  }
  _expect('parameter null dibuang', !cleaned.containsKey('empty'));
  _expect('angka dipertahankan', cleaned['duration_ms'] == 128);
  _expect('boolean dipertahankan', cleaned['ok'] == true);
  _expect(
    'string panjang dipotong ke 100 karakter',
    (cleaned['long_note'] as String).length == 100,
    detail: (cleaned['long_note'] as String).length,
  );
  _expect(
    'tidak ada nilai sensitif tersisa di payload',
    !jsonEncode(cleaned).contains('gsk_live_rahasia') &&
        !jsonEncode(cleaned).contains('polinema.ac.id'),
  );

  stdout.writeln('\n== 2. Event Analytics beta_feedback_sent ==');
  final telemetry = MemoryTelemetry();
  await telemetry.logEvent(TelemetryEvent.betaFeedback(screenName: 'home'));
  _expect('satu event tercatat', telemetry.events.length == 1);
  final event = telemetry.events.single;
  stdout.writeln('  event : $event');
  _expect('nama event benar', event.name == 'beta_feedback_sent');
  _expect(
    'parameter hanya screen_name',
    event.parameters.length == 1 && event.parameters['screen_name'] == 'home',
  );

  stdout.writeln('\n== 3. Event dengan parameter sensitif ==');
  await telemetry.logEvent(
    TelemetryEvent('beta_feedback_sent', {
      'screen_name': 'home',
      'session_token': 'jwt-rahasia',
      'user_email': 'a@b.c',
    }),
  );
  final second = telemetry.events.last;
  stdout.writeln('  event : $second');
  _expect(
    'token dan email tersaring saat logEvent',
    second.parameters.length == 1 && second.parameters['screen_name'] == 'home',
  );

  stdout.writeln('\n== 4. Validasi nama event ==');
  for (final bad in ['', '1event', 'event dengan spasi', 'a' * 41]) {
    var threw = false;
    try {
      TelemetryEvent(bad);
    } on ArgumentError {
      threw = true;
    }
    _expect(
      'nama "${bad.length > 12 ? '${bad.substring(0, 12)}…' : bad}" ditolak',
      threw,
    );
  }
  _expect(
    'nama 40 karakter diterima',
    TelemetryEvent('a' * 40).name.length == 40,
  );

  stdout.writeln('\n== 5. Error non-fatal buatan ==');
  final stack = StackTrace.current;
  await telemetry.recordError(
    StateError('Uji error non-fatal Crashlytics (beta)'),
    stack,
    reason: 'beta_telemetry_check',
  );
  final recorded = telemetry.errors.single;
  stdout.writeln('  error : $recorded');
  _expect('satu error tercatat', telemetry.errors.length == 1);
  _expect('ditandai non-fatal', recorded.fatal == false);
  _expect('alasan tercatat', recorded.reason == 'beta_telemetry_check');
  _expect('stack trace ikut terkirim', recorded.stack.toString().isNotEmpty);

  stdout.writeln('\n== Ringkasan ==');
  stdout.writeln(
    '  $_checks pemeriksaan, ${_checks - _failed} lulus, $_failed gagal',
  );
  stdout.writeln(
    '  Catatan: verifikasi ini tidak menghubungi Firebase, jadi tidak membuktikan\n'
    '  event/crash benar-benar sampai ke dashboard. Bukti dashboard harus dari\n'
    '  build beta di perangkat (lihat docs/release-report.md).',
  );
  if (_failed > 0) exitCode = 1;
}
