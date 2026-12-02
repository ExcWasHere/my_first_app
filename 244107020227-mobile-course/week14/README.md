# Minggu 14 - Deployment dan Monitoring

Project ini adalah salinan `week13` (CI/CD) yang disiapkan sebagai **kandidat
beta** Minggu 14: versi dinaikkan, Firebase Crashlytics + Analytics dipasang,
dan ada bukti pemeriksaan yang bisa dijalankan tanpa perangkat.

## 1. Versi kandidat

| Item | Nilai |
|---|---|
| `version` di `pubspec.yaml` | `1.0.2+14` |
| Version name / versionCode Android | `1.0.2` / `14` |
| Basis commit | `18a2ed0` (CI week13) |
| Build number sebelumnya | `+13` |

Build number dinaikkan setiap unggahan baru. `1.0.2` dipakai karena Minggu 14
menambah telemetri, bukan mengubah perilaku fitur yang sudah ada.

## 2. Telemetri

| Berkas | Isi |
|---|---|
| `lib/core/telemetry/telemetry.dart` | Kontrak `Telemetry` (`logEvent`, `recordError`) |
| `lib/core/telemetry/telemetry_event.dart` | `TelemetryEvent`, validasi nama event, factory `betaFeedback` |
| `lib/core/telemetry/sensitive_data.dart` | `sanitizeTelemetryParameters` (buang token/email/API key, potong nilai >100 karakter) |
| `lib/core/telemetry/firebase_telemetry.dart` | Implementasi Firebase Analytics + Crashlytics |
| `lib/core/telemetry/memory_telemetry.dart` | Sink in-memory untuk test dan `script.dart` |
| `lib/core/telemetry/crash_handlers.dart` | `installCrashHandlers()`: `FlutterError.onError` + `PlatformDispatcher.onError` |
| `lib/core/telemetry/telemetry_providers.dart` | `telemetryProvider` (dapat di-override) |

Event yang dicatat: `beta_feedback_sent` dengan satu parameter `screen_name`
(nilai `home`). Isi masukan pengguna tidak pernah dikirim; hanya jumlah kiriman
yang terlihat di dashboard.

Aksi uji di AppBar (sementara, hapus sebelum produksi):

- ikon masukan (`feedback_outlined`) - mengirim `beta_feedback_sent`;
- ikon error (`report_gmailerrorred_outlined`) - mengirim satu error non-fatal
  `StateError` dengan `reason: beta_telemetry_check` ke Crashlytics.

## 3. Pemeriksaan lokal

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
dart run script.dart      # verifikasi telemetri tanpa device
```

| Perintah | Hasil |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | 88 berkas, 0 berubah |
| `flutter analyze --fatal-infos` | `No issues found!` |
| `flutter test` | 84 tes lulus, 0 gagal |
| `dart run script.dart` | 24 pemeriksaan, 24 lulus, 0 gagal |

`script.dart` hanya menguji bagian telemetri yang murni Dart: sanitasi
parameter, bentuk event `beta_feedback_sent`, validasi nama event, dan
pencatatan error non-fatal. Script **tidak** menghubungi Firebase, jadi tidak
membuktikan event/crash sampai ke dashboard.

## 4. Artefak dan distribusi

AAB sengaja tidak dibangun di jobsheet ini (artefak AAB dipakai untuk project
PBL). Distribusi ke Play Console/Firebase App Distribution butuh akun yang
tidak tersedia di lingkungan ini; rincian dan keterbatasannya ada di
`docs/release-report.md`.

## 5. CI

`.github/workflows/flutter-ci-week14.yml` menjalankan format, analyze, test,
`dart run script.dart`, build APK release, lalu mengunggah APK +
`release-metadata.txt` (commit, versi, sha256). Tidak ada langkah build AAB.
