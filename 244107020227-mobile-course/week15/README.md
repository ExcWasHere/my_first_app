# README - Minggu 15: Secure Mobile Development

Project ini adalah salinan `week14` (kandidat beta dengan Crashlytics +
Analytics) yang di-*hardening* menurut jobsheet Minggu 15. Versi naik dari
`1.0.2+14` menjadi **`1.0.3+15`**.

Tidak ada perubahan fitur untuk pengguna; seluruh perubahan menyentuh
penyimpanan, log, konfigurasi jaringan, manifest Android, dan pipeline build.

## Tujuan dan ruang lingkup

| Aspek | Cakupan |
|---|---|
| Aplikasi | Campus Notify (Flutter, Android release), package `com.example.week6` |
| Yang ditinjau | kode Dart `lib/`, `AndroidManifest.xml`, Gradle, `.gitignore`, workflow CI |
| Yang tidak ditinjau | backend kampus (tidak ada di repositori), iOS (build tidak tersedia di mesin ini), kode native Kotlin (hanya `MainActivity` bawaan) |
| Metode | review statis + `grep` terarah + `flutter analyze --fatal-infos` + unit test negatif |
| Tanpa | emulator/perangkat, `adb`, MobSF, uji dinamis jaringan |

## Hasil ringkas

| # | Temuan | Severity | Status | Bukti |
|---|---|---|---|---|
| SEC-001 | `TokenStore.clear()` memakai `deleteAll()`, ikut menghapus API key AI dan kuota pengguna | Tinggi | Diperbaiki | `test/token_store_clear_test.dart` |
| SEC-002 | Token FCM tampil 12 karakter di layar, termasuk pada build release | Sedang | Diperbaiki | `test/format_test.dart` |
| SEC-003 | `allowBackup` aktif, cleartext traffic diizinkan | Tinggi | Diperbaiki | `AndroidManifest.xml`, `res/xml/network_security_config.xml` |
| SEC-004 | 8 `debugPrint` tanpa penjaga `kDebugMode`, tanpa redaksi | Tinggi | Diperbaiki | `test/safe_log_test.dart` |
| SEC-005 | Base URL API tertanam di kode | Rendah | Diperbaiki | `test/app_config_test.dart` |
| SEC-006 | Build tanpa obfuscation; `.gitignore` belum menjaga keystore/`.env` | Tinggi | Diperbaiki | `.github/workflows/flutter-ci-week15.yml` |

Rincian temuan, bukti sebelum/sesudah, dan verifikasi: `docs/security-review.md`.
Risiko sisa dan keputusan menerima risiko: `docs/risk-register.md`.
Aset, aktor, jalur serangan, dan pemetaan OWASP: `docs/threat-model.md`.
Bukti teks terminal: `docs/evidence.md`.

## Berkas yang berubah

| Berkas | Perubahan |
|---|---|
| `lib/core/logging/safe_log.dart` | **baru** - `redactSensitive()` dan `safeLog()` (hanya debug, selalu diredaksi) |
| `lib/core/config/app_config.dart` | **baru** - `apiBaseUrl` dari `--dart-define`, cek skema HTTPS |
| `lib/infrastructure/storage/token_store.dart` | `clear()` menghapus dua kunci token saja |
| `lib/infrastructure/network/api_client.dart` | base URL dari `AppConfig` |
| `lib/core/format.dart` | `maskToken` hanya 4 karakter terakhir, token pendek jadi `****` |
| `lib/features/home/presentation/pages/home_page.dart` | tile token FCM dan tombol error uji hanya `kDebugMode` |
| `lib/features/notifications/presentation/providers/push_providers.dart` | `debugPrint` menjadi `safeLog` |
| `lib/features/notifications/data/fcm_push_repository.dart` | `debugPrint` menjadi `safeLog` |
| `lib/features/announcements/data/hive_announcement_cache.dart` | `debugPrint` menjadi `safeLog` |
| `android/app/src/main/AndroidManifest.xml` | backup mati, cleartext mati, network security config |
| `android/app/src/main/res/xml/network_security_config.xml` | **baru** - tolak cleartext, hanya CA sistem |
| `.gitignore` | `*.jks`, `*.keystore`, `key.properties`, `.env*`, `secrets.json` |
| `pubspec.yaml` | `version: 1.0.3+15` |

## Perintah verifikasi

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test

# pencarian nilai sensitif (hasil ditinjau manual)
grep -RIn --exclude-dir=build --exclude-dir=.dart_tool \
  -E "(api[_-]?key|secret|password|token)" lib

# pastikan tidak ada material signing ter-commit
git ls-files | grep -E '(^|/)(key\.properties|.*\.jks|.*\.keystore|\.env(\..*)?)$'

# build ter-obfuscate
flutter build apk --release \
  --obfuscate \
  --split-debug-info=build/symbols \
  --dart-define=API_BASE_URL=https://example-campus-api.test
```

Hasil yang tercatat: `dart format` 93 berkas 0 berubah, `flutter analyze
--fatal-infos` bersih, `flutter test` 100 lulus, build APK ter-obfuscate
berhasil (47,5 MB, `build/symbols` berisi 3 berkas simbol). Nama kelas Dart
hilang dari `libapp.so` (`TokenStore`, `GroqChatRepository`, dan sejenisnya
tidak lagi ditemukan). Angka lengkap ada di `docs/evidence.md`.

## Konfigurasi build

| Variabel | Sifat | Nilai contoh |
|---|---|---|
| `API_BASE_URL` | konfigurasi, bukan rahasia | `https://example-campus-api.test` |

Nilai rahasia (keystore, `key.properties`, API key) tidak boleh masuk repositori
dan tidak boleh dicetak di log pipeline. Lihat `docs/risk-register.md` R2.

## Keterbatasan

Uji dinamis (storage di perangkat, penolakan cleartext, backup) tidak dijalankan
karena tidak memakai perangkat/emulator. Semua bukti berupa teks terminal yang
dapat dijalankan ulang, tanpa tangkapan layar. Daftar lengkap: `docs/evidence.md`
bagian 5.

Jalankan build dan test secara **berurutan**, jangan bersamaan: perintah test
menulis ulang `GeneratedPluginRegistrant.java` dengan plugin dev dan membuat
build release gagal (`package dev.flutter.plugins.integration_test does not
exist`).
