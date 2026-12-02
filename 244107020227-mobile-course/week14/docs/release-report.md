# Laporan Rilis Beta - Campus Notify (Minggu 14)

Tanggal penyusunan: 2026-12-02
Project: `244107020227-mobile-course/week14` (salinan `week13`)

## 0. Ringkasan keputusan

**Status: belum boleh diperluas ke beta eksternal.** Telemetri sudah
terpasang dan terverifikasi secara lokal, tetapi belum ada satu pun bukti
dashboard (event Analytics maupun laporan Crashlytics) karena build beta belum
pernah dijalankan di perangkat. Distribusi juga belum dilakukan karena tidak
ada akses Play Console/Firebase App Distribution di lingkungan ini.

Keputusan ini mengikuti aturan jobsheet: bukti dashboard dan distribusi tidak
dibuat-buat. Bagian 6 menjelaskan demonstrasi alternatif dan batasnya.

## 1. Kandidat rilis

| Item | Nilai |
|---|---|
| Version name | `1.0.2` |
| Build number / versionCode | `14` |
| `pubspec.yaml` | `version: 1.0.2+14` |
| Basis commit | `18a2ed0` - `ci(week13): tambah workflow Flutter CI dengan build APK dan AAB` |
| Perubahan dibanding Minggu 13 | telemetri (Crashlytics + Analytics), versi, `script.dart`, workflow week14 |
| Catatan rilis | "Menambah pemantauan crash dan satu event Analytics non-sensitif untuk pengujian beta." |

Perubahan Minggu 14 masih berada di working tree di atas `18a2ed0`; hash commit
kandidat harus diisi setelah perubahan ini di-commit dan diberi tag.

Perubahan perilaku yang perlu diketahui tester: tidak ada perubahan alur fitur.
Yang bertambah hanya dua aksi di AppBar (masukan beta dan error uji non-fatal).

## 2. Hasil pemeriksaan (dijalankan, bukan perkiraan)

Lingkungan: Windows, Flutter 3.41.7 stable, Dart 3.11.5. Semua bukti di bagian
ini disalin apa adanya dari terminal; tidak ada tangkapan layar.

| Perintah | Hasil |
|---|---|
| `flutter pub get` | 6 dependency berubah; `firebase_crashlytics 5.4.1`, `firebase_analytics 12.6.1` |
| `dart format --output=none --set-exit-if-changed .` | 88 berkas, 0 berubah |
| `flutter analyze --fatal-infos` | `No issues found!` |
| `flutter test` | 84 lulus, 0 gagal |
| `dart run script.dart` | 24 pemeriksaan, 24 lulus, 0 gagal (output lengkap di bagian 6) |
| `flutter build apk --release` | berhasil (output di bagian 3) |

### 2.1 Dependency

```
$ flutter pub get
Got dependencies!
45 packages have newer versions incompatible with dependency constraints.
Try `flutter pub outdated` for more information.
```

Versi terkunci di `pubspec.lock`: `firebase_analytics 12.6.1`,
`firebase_crashlytics 5.4.1`.

### 2.2 Format

```
$ dart format --output=none --set-exit-if-changed .
Formatted 88 files (0 changed) in 0.88 seconds.
```

### 2.3 Analyze

```
$ flutter analyze --fatal-infos
Analyzing week14...
No issues found! (ran in 12.3s)
```

### 2.4 Test

```
$ flutter test | tail -2
00:12 +83: D:/MobileLearn/my_first_app/244107020227-mobile-course/week14/test/login_page_test.dart: LoginPage error jaringan dari repository ditampilkan
00:12 +84: All tests passed!
```

Test baru: `test/beta_feedback_button_test.dart` (2 kasus) - memastikan dialog
yang dibatalkan tidak mengirim event, dan pengiriman masukan hanya mencatat
`beta_feedback_sent` + `screen_name: home` tanpa isi teks masukan.

Perintah yang **sengaja tidak dijalankan**: `flutter build appbundle --release`
(artefak AAB untuk project PBL, bukan jobsheet ini).

## 3. Artefak

```
$ flutter build apk --release
Running Gradle task 'assembleRelease'...                          126.3s
√ Built build\app\outputs\flutter-apk\app-release.apk (50.6MB)
```

```
$ stat -c%s build/app/outputs/flutter-apk/app-release.apk
53094196
$ sha256sum build/app/outputs/flutter-apk/app-release.apk
d8a765ab6550c5a91a2fc38611933f8c7dfa569a22b486f6f4255dc8a2522716  build/app/outputs/flutter-apk/app-release.apk
$ ls -l build/app/outputs/mapping/release/mapping.txt
-rwxrwxrwx 1 somebody somegroup 21855394 Dec  2 12:26 build/app/outputs/mapping/release/mapping.txt
```

| Artefak | Sumber | Ukuran |
|---|---|---|
| `build/app/outputs/flutter-apk/app-release.apk` | `flutter build apk --release` (lokal) dan job CI `Build APK (beta candidate)` | 53.094.196 byte ≈ **50,6 MiB** |
| `build/app/outputs/mapping/release/mapping.txt` | plugin Crashlytics (deobfuscation) | 21.855.394 byte |
| AAB | tidak dibuat, sesuai arahan; jalur produksi tetap `flutter build appbundle --release` | - |
| `release-metadata.txt` | job CI (commit, versi, sha256 APK) | - |

Build APK release **berhasil**. Ini sekaligus membuktikan konfigurasi plugin
`com.google.firebase.crashlytics` 3.0.6 tidak merusak build Android: plugin
berjalan sampai menghasilkan `mapping.txt` untuk deobfuscation, dan
`firebase-analytics`/`firebase-crashlytics` ikut ter-bundle di APK.

sha256 di atas adalah hash artefak hasil build terakhir di mesin ini. Build
ulang menghasilkan hash berbeda (timestamp signing), jadi hash yang dipakai
untuk kandidat rilis adalah yang tercatat di `release-metadata.txt` milik job
CI.

Catatan signing: `android/app/build.gradle.kts` masih memakai
`signingConfigs.getByName("debug")` untuk build release (bawaan template).
Build seperti ini bisa dipasang untuk uji internal, tetapi **tidak layak
diunggah ke Play Console**; signing release harus dibuat lebih dulu.

## 4. Konfigurasi telemetri

| Berkas | Perubahan |
|---|---|
| `pubspec.yaml` | `firebase_crashlytics: ^5.4.1`, `firebase_analytics: ^12.6.1` |
| `android/settings.gradle.kts` | `id("com.google.firebase.crashlytics") version "3.0.6" apply false` |
| `android/app/build.gradle.kts` | `id("com.google.firebase.crashlytics")` |
| `lib/main.dart` | `installCrashHandlers()` setelah `Firebase.initializeApp()` |
| `lib/core/telemetry/crash_handlers.dart` | `FlutterError.onError = recordFlutterFatalError`; `PlatformDispatcher.instance.onError` mencatat fatal lalu `return true` |

Project Firebase yang dipakai: `week6-mobile` (dari `android/app/google-services.json`
yang sudah ada sejak Minggu 12), package `com.example.week6`.

Event yang direncanakan dan artinya:

| Event | Parameter | Arti | Data sensitif |
|---|---|---|---|
| `beta_feedback_sent` | `screen_name` (String, nilai `home`) | tester mengirim masukan beta | tidak ada - isi masukan tidak dikirim |

Aturan sanitasi di `sensitive_data.dart`: kunci yang mengandung `token`,
`email`, `password`, `secret`, `api_key`, `apikey`, `authorization`, `user_id`,
`userid`, `uid`, `phone`, `address`, `jwt`, atau `cookie` dibuang; parameter
`null` dibuang; string dipotong ke 100 karakter; hanya `String`/`num`/`bool`
yang diteruskan.

## 5. Bukti distribusi dan uji di perangkat

**Tidak ada.** Tidak ada build yang dipasang di perangkat tester, tidak ada
tautan opt-in, tidak ada dashboard yang diperiksa. Alasannya:

1. Play Console dan Firebase App Distribution butuh akun/proyek yang tidak
   dapat diakses dari lingkungan kerja ini.
2. Pengujian di perangkat nyata tidak dilakukan atas permintaan pemilik
   project (kapasitas penyimpanan perangkat), sehingga verifikasi diarahkan ke
   `script.dart`.

Karena itu, bukti berikut **kosong dengan sengaja**:

| Bukti | Status |
|---|---|
| Tautan opt-in internal testing | belum ada |
| Daftar tester + versi build yang dipasang | belum ada |
| Event `beta_feedback_sent` di dashboard Analytics | belum ada |
| Laporan error di dashboard Crashlytics | belum ada |
| Crash-free users/sessions | belum ada data |

Laporan ini tidak memuat tangkapan layar dashboard: tidak ada dashboard yang
bisa diakses, jadi tidak ada yang bisa difoto. Semua bukti yang dilampirkan
adalah teks terminal yang bisa dijalankan ulang dengan perintah yang tertulis.

## 6. Demonstrasi alternatif dan keterbatasannya

Yang benar-benar dilakukan sebagai pengganti bukti dashboard: `dart run
script.dart` menjalankan 24 pemeriksaan pada jalur telemetri. Output lengkap:

```
$ dart run script.dart
Running build hooks...Running build hooks...== 1. Sanitasi parameter telemetri ==
  masuk : ["screen_name","fcm_token","api_key","user_email","authorization","user_id","duration_ms","ok","empty","long_note"]
  keluar: ["screen_name","duration_ms","ok","long_note"]
  PASS  screen_name dipertahankan
  PASS  fcm_token dibuang
  PASS  api_key dibuang
  PASS  user_email dibuang
  PASS  authorization dibuang
  PASS  user_id dibuang
  PASS  parameter null dibuang
  PASS  angka dipertahankan
  PASS  boolean dipertahankan
  PASS  string panjang dipotong ke 100 karakter
  PASS  tidak ada nilai sensitif tersisa di payload

== 2. Event Analytics beta_feedback_sent ==
  PASS  satu event tercatat
  event : beta_feedback_sent({screen_name: home})
  PASS  nama event benar
  PASS  parameter hanya screen_name

== 3. Event dengan parameter sensitif ==
  event : beta_feedback_sent({screen_name: home})
  PASS  token dan email tersaring saat logEvent

== 4. Validasi nama event ==
  PASS  nama "" ditolak
  PASS  nama "1event" ditolak
  PASS  nama "event dengan…" ditolak
  PASS  nama "aaaaaaaaaaaa…" ditolak
  PASS  nama 40 karakter diterima

== 5. Error non-fatal buatan ==
  error : NON-FATAL StateError: Bad state: Uji error non-fatal Crashlytics (beta) (reason: beta_telemetry_check)
  PASS  satu error tercatat
  PASS  ditandai non-fatal
  PASS  alasan tercatat
  PASS  stack trace ikut terkirim

== Ringkasan ==
  24 pemeriksaan, 24 lulus, 0 gagal
  Catatan: verifikasi ini tidak menghubungi Firebase, jadi tidak membuktikan
  event/crash benar-benar sampai ke dashboard. Bukti dashboard harus dari
  build beta di perangkat (lihat docs/release-report.md).
```

Batasnya: script memakai `MemoryTelemetry`, bukan Firebase. Script membuktikan
**apa yang akan dikirim**, bukan bahwa Firebase menerimanya. Verifikasi
penerimaan tetap wajib diambil dari build beta di perangkat, dan buktinya
dicatat sebagai teks (nama event, versi, perangkat, stack trace) di bagian 5.

## 7. Temuan

| # | Temuan | Dampak | Bukti | Status |
|---|---|---|---|---|
| 1 | Signing release masih memakai kunci debug | build bisa dipasang untuk uji internal, tetapi ditolak/tidak layak untuk Play Console | `android/app/build.gradle.kts` baris `signingConfig = signingConfigs.getByName("debug")` | terbuka - harus diperbaiki sebelum unggah ke track |
| 2 | Tombol error uji non-fatal ikut ter-build di release | tester bisa mengirim error palsu ke Crashlytics sehingga crash-free rate tercemar | `home_page.dart` aksi `DebugNonFatalErrorButton` | diterima sementara, hapus sebelum produksi |
| 3 | Belum ada bukti telemetri sampai ke dashboard | tidak bisa menyimpulkan kualitas rilis dari data agregat | bagian 5 dan 6 | terbuka - perlu build di perangkat |
| 4 | Test tombol masukan beta gagal pada percobaan pertama: `TextEditingController was used after being disposed` | dialog memakai controller milik pemanggil yang sudah di-dispose saat animasi keluar berjalan | output `flutter test test/beta_feedback_button_test.dart` | **diperbaiki** - controller dipindah ke `_BetaFeedbackDialogState` |
| 5 | `flutter analyze` sempat gagal: `Undefined name 'kDebugMode'` lalu `Unused import 'package:flutter/foundation.dart'` | build tidak lolos analyze | output `flutter analyze --fatal-infos` | **diperbaiki** - gerbang `kDebugMode` dihapus, tombol uji selalu tampil dan didokumentasikan sebagai sementara |

Temuan 4 dan 5 adalah bug nyata yang tertangkap sebelum rilis, bukan masalah
lingkungan. Keduanya sudah ditutup dan diverifikasi ulang dengan perintah yang
sama.

## 8. Keputusan

1. **Tahan perluasan distribusi.** Belum ada bukti dashboard dan belum ada uji
   perangkat, jadi syarat untuk memperluas beta belum terpenuhi.
2. **Lanjutkan persiapan teknis.** Kode telemetri, versi, dan CI sudah siap;
   yang kurang hanya bukti eksekusi di perangkat.
3. **Perbaiki signing release sebelum unggah ke Play Console** (temuan 1).
4. **Hapus tombol error uji sebelum build produksi** (temuan 2).

Penanggung jawab: pemilik project. Versi perbaikan yang diusulkan: `1.0.3+15`
bila signing dan penghapusan tombol uji dikerjakan, tanpa perubahan perilaku
fitur.

## 9. Langkah berikutnya

1. Buat signing release (`key.properties` + keystore, jangan di-commit), lalu
   `flutter build appbundle --release` untuk jalur Play Console.
2. Unggah ke **Internal testing** (atau Firebase App Distribution bila belum
   ada akses Play Console), undang 1-3 tester, catat email tester + versi build.
3. Di perangkat tester: buka beranda, kirim masukan beta, tekan tombol error
   uji non-fatal, lalu tunggu pemrosesan.
4. Ambil bukti dashboard dalam bentuk teks: nama event `beta_feedback_sent`
   dengan parameter `screen_name=home`, versi `1.0.2 (14)`, model perangkat +
   versi Android, dan stack trace error uji. Salin ke tabel bagian 5 (tanpa
   tangkapan layar).
5. Periksa crash-free users/sessions setelah 24 jam. Bila ada crash pada alur
   utama (login, daftar pengumuman, chat), hentikan distribusi dan catat
   alasannya di laporan ini.
6. Hapus tombol error uji, lalu rilis `1.0.3+15`.

## 10. Penggunaan AI

| Aspek | Isi |
|---|---|
| Alat | asisten koding berbasis model bahasa di dalam editor |
| Yang dibantu | struktur modul telemetri, sanitasi parameter, `script.dart`, workflow CI, dan draf laporan ini |
| Konteks yang diberikan | struktur folder `week13`, `pubspec.yaml`, `main.dart`, `home_page.dart`, `android/app/build.gradle.kts`, `settings.gradle.kts`, kontrak `PushRepository`, dan isi jobsheet Minggu 14 |
| Konteks yang **tidak** diberikan | `google-services.json` isinya, token FCM, JWT, API key Groq, `token_store.dart`, `api_client.dart`, data pengguna |
| Log yang disamarkan | tidak ada log produksi yang dianalisis; contoh payload pada `script.dart` memakai nilai palsu (`gsk_live_rahasia`, `a@b.c`, `jwt-rahasia`) |
| Verifikasi saran AI | setiap saran dijalankan: `dart format`, `flutter analyze --fatal-infos`, `flutter test`, `dart run script.dart`, `flutter build apk --release`. Dua saran awal salah (controller dialog di-dispose terlalu cepat, `kDebugMode` tanpa import) dan diperbaiki setelah analyze/test menunjukkannya |
| Saran AI yang ditolak | menambahkan `dart:ui` untuk `PlatformDispatcher` (analyzer menandai import tak perlu karena `flutter/foundation.dart` sudah menyediakannya) |

## 11. Refleksi

- **Bukti sebelum memperluas beta:** build yang bisa ditelusuri (commit +
  versi), hasil format/analyze/test, event dan crash yang benar-benar muncul di
  dashboard dengan versi yang cocok, plus laporan alur utama dari tester. Data
  agregat saja bukan bukti akar masalah.
- **Menahan atau melanjutkan:** tahan bila crash menyentuh alur utama, bila
  versi di dashboard tidak cocok dengan build yang dibagikan, atau bila belum
  ada bukti sama sekali. Saat ini kondisi ketiga belum terpenuhi, jadi rilis
  ditahan.
- **Data yang tidak perlu dikirim:** isi masukan, email, token FCM, JWT, API
  key, ID pengguna, nomor telepon, dan alamat. Yang cukup: nama event, nama
  layar, dan penanda versi yang sudah disediakan Firebase secara otomatis.
