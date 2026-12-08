# Bukti Verifikasi (teks terminal)

Minggu 15 tidak memakai tangkapan layar. Semua bukti di bawah adalah output
terminal yang dapat dijalankan ulang dengan perintah yang tertulis. Lingkungan:
Windows, Flutter 3.41.7 stable, Dart 3.11.5.

## 1. Pemeriksaan statis dan test

```
$ dart format --output=none --set-exit-if-changed .
Formatted 93 files (0 changed) in 0.15 seconds.
```

```
$ flutter analyze --fatal-infos
Analyzing week15...
No issues found! (ran in 7.3s)
```

```
$ flutter test
00:08 +99: .../test/login_page_test.dart: LoginPage error jaringan dari repository ditampilkan
00:08 +100: All tests passed!
```

100 test lulus (86 dari Minggu 14 + 14 test baru untuk hardening Minggu 15).

## 2. Test per perbaikan

### SEC-001 - cakupan `TokenStore.clear()`

```
$ flutter test test/token_store_clear_test.dart
+0: logout menghapus token sesi
+1: logout tidak menghapus API key AI pengguna
+2: logout tidak mereset kuota AI harian
+3: logout tetap membersihkan token walau kuota tersimpan
+4: All tests passed!
```

**Bukti sebelum perbaikan** (kode `clear()` dikembalikan sementara ke
`deleteAll()`, test dijalankan, lalu kode dipulihkan):

```
$ flutter test test/token_store_clear_test.dart
00:00 +1 -1: logout tidak menghapus API key AI pengguna [E]
  Expected: 'gsk_pengguna_tetap_ada'
    Actual: <null>
00:00 +1 -2: logout tidak mereset kuota AI harian [E]
  Expected: <4>
    Actual: <5>
00:00 +1 -3: logout tetap membersihkan token walau kuota tersimpan [E]
  Expected: <4>
    Actual: <5>
00:00 +1 -3: Some tests failed.
```

### SEC-002 - masking token

```
$ flutter test test/format_test.dart
+0: routeFromMessage tanpa route -> home
+1: routeFromMessage menambahkan / di depan bila belum ada
+2: routeFromMessage route yang sudah diawali / dibiarkan
+3: maskToken (SEC-002) null -> belum ada
+4: maskToken (SEC-002) string kosong -> belum ada
+5: maskToken (SEC-002) hanya 4 karakter terakhir yang terlihat
+6: maskToken (SEC-002) 12 karakter pertama tidak lagi ditampilkan
+7: maskToken (SEC-002) token pendek tidak membocorkan isi
+8: All tests passed!
```

### SEC-004 - redaksi log

```
$ flutter test test/safe_log_test.dart
+0: redactSensitive menyamarkan bearer token
+1: redactSensitive menyamarkan email
+2: redactSensitive menyamarkan pasangan kunci dan nilai
+3: redactSensitive menyamarkan token panjang tanpa label
+4: redactSensitive pesan tanpa data sensitif dibiarkan
+5: redactSensitive pesan dengan panjang token saja tetap terbaca
+6: safeLog tidak melempar pada build debug
+7: All tests passed!
```

### SEC-005 - konfigurasi base URL

```
$ flutter test test/app_config_test.dart
+0: base URL memakai HTTPS
+1: base URL tidak berakhir dengan garis miring
+2: base URL tidak memuat nilai rahasia
+3: All tests passed!
```

## 3. Pencarian nilai sensitif

```
$ grep -RIn --exclude-dir=build --exclude-dir=.dart_tool \
    -E "(api[_-]?key|secret|password|token)" lib | wc -l
70
```

70 baris ditinjau manual: semuanya nama variabel, nama kunci secure storage,
komentar, atau pola redaksi di `safe_log.dart` dan `sensitive_data.dart`.

Pemeriksaan nilai literal:

```
$ grep -RIn --exclude-dir=build --exclude-dir=.dart_tool \
    -E "(api[_-]?key|secret|password|token)\s*[:=]\s*['\"][^'\"]{6,}" lib
$ echo $?
1
```

Tidak ada satu pun nilai rahasia literal (exit code 1 = tidak ada kecocokan).

`debugPrint` yang tersisa:

```
$ grep -rn "debugPrint" lib
lib\core\logging\safe_log.dart:35:/// `debugPrint` biasa tetap menulis pada build release bila dipanggil tanpa
```

Hanya komentar dokumentasi.

## 4. Konfigurasi dan build

Material signing / secret di repository:

```
$ git ls-files | grep -E '(^|/)(key\.properties|.*\.jks|.*\.keystore|\.env(\..*)?)$'
$ echo $?
1
```

Manifest Android setelah hardening:

```
$ grep -n -A6 '<application' android/app/src/main/AndroidManifest.xml | head -8
    <application
        android:label="week10"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:allowBackup="false"
        android:fullBackupContent="false"
        android:usesCleartextTraffic="false"
        android:networkSecurityConfig="@xml/network_security_config">
```

Build ter-obfuscate:

Build APK release ter-obfuscate:

```
$ flutter build apk --release \
    --obfuscate \
    --split-debug-info=build/symbols \
    --dart-define=API_BASE_URL=https://example-campus-api.test
Running Gradle task 'assembleRelease'...                          380.1s
√ Built build\app\outputs\flutter-apk\app-release.apk (47.5MB)
exit=0
```

```
$ ls -l build/symbols
-rwxrwxrwx 1 somebody somegroup 2427632 Dec  8 14:54 app.android-arm.symbols
-rwxrwxrwx 1 somebody somegroup 2846104 Dec  8 14:54 app.android-arm64.symbols
-rwxrwxrwx 1 somebody somegroup 2846136 Dec  8 14:54 app.android-x64.symbols
$ stat -c%s build/app/outputs/flutter-apk/app-release.apk
49834132
$ sha256sum build/app/outputs/flutter-apk/app-release.apk
8c0e68fd7864d33c7043a04e20c2b0dd09bf4a230ce09cbd066ab5a681827f23  build/app/outputs/flutter-apk/app-release.apk
```

Bukti obfuscation bekerja: nama kelas Dart di `lib/arm64-v8a/libapp.so`
dibandingkan antara APK Minggu 14 (tanpa obfuscation) dan Minggu 15.

```
$ for name in GroqChatRepository TokenStore SecureUsageQuotaRepository AuthRepositoryImpl; do
    printf "%-28s week14=%s week15=%s\n" "$name" \
      "$(strings w14/lib/arm64-v8a/libapp.so | grep -c "$name")" \
      "$(strings w15/lib/arm64-v8a/libapp.so | grep -c "$name")"
  done
GroqChatRepository           week14=2 week15=0
TokenStore                   week14=1 week15=0
SecureUsageQuotaRepository   week14=1 week15=0
AuthRepositoryImpl           week14=1 week15=0
```

```
$ printf "week14=%s week15=%s\n" \
    "$(strings w14/lib/arm64-v8a/libapp.so | grep -c Repository)" \
    "$(strings w15/lib/arm64-v8a/libapp.so | grep -c Repository)"
week14=31 week15=1
```

Satu sisa kecocokan di week15 adalah teks pesan
`pushRepositoryProvider harus di-override di ProviderScope (main.dart)`, yaitu
string literal yang memang harus terbaca, bukan nama simbol. Ukuran
`libapp.so` turun dari 5.964.720 menjadi 4.981.680 byte.

Catatan build: percobaan pertama gagal karena `flutter test`/`flutter analyze`
dijalankan bersamaan dengan build. Perintah test menulis ulang
`android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`
dengan plugin dev (`integration_test`), lalu build release membaca berkas itu:

```
GeneratedPluginRegistrant.java:49: error: package dev.flutter.plugins.integration_test does not exist
BUILD FAILED in 9m 42s
```

Setelah berkas hasil generate dihapus dan build dijalankan sendiri, build
berhasil. Kegagalan itu bukan cacat kode aplikasi, dan bukan pula temuan
keamanan; dicatat agar urutan perintah tidak diulang.


## 5. Keterbatasan (yang tidak diuji)

| Hal yang tidak dijalankan | Alasan | Bukti yang dipakai sebagai gantinya |
|---|---|---|
| Uji di emulator/perangkat | Permintaan pemilik project (kapasitas penyimpanan) | `flutter analyze --fatal-infos` + `flutter test` |
| `adb shell run-as ... cat shared_prefs/...` | Butuh perangkat | Desain storage: token & API key hanya di `flutter_secure_storage`; cache Hive hanya data publik |
| Membuktikan backup gagal diekstrak | Butuh perangkat | `allowBackup=false` + `fullBackupContent=false` pada manifest |
| Membuktikan HTTP ditolak runtime | Butuh perangkat | `usesCleartextTraffic=false` + `network_security_config` menolak cleartext |
| Membuktikan log release kosong | Butuh build di perangkat | `safeLog` dijaga `kDebugMode` + semua `debugPrint` sensitif dihapus |
| Uji `apksigner verify` / signing release | Keystore produksi tidak ada | Dicatat sebagai risiko terbuka R2 |
| MobSF / analisis binary | Tidak tersedia di lingkungan ini | Obfuscation disiapkan di CI dan diverifikasi lewat build |
| Uji otorisasi server (401/403/IDOR) | Backend tidak ada di repositori | Dicatat sebagai risiko terbuka R4 |

Tidak ada bukti yang dibuat-buat: bagian yang tidak dijalankan dinyatakan
eksplisit di atas dan di `docs/risk-register.md`.
