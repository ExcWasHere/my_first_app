# Security Review - Campus Notify (Minggu 15)

Ruang lingkup: kode Dart di `week15/lib`, konfigurasi Android (`AndroidManifest.xml`,
`build.gradle.kts`, `res/xml/network_security_config.xml`), `.gitignore`, dan
workflow CI. Basis pembanding: `week14` (versi `1.0.2+14`).

Metode: review statis manual + `grep` terarah + `flutter analyze --fatal-infos` +
unit test negatif. **Tidak ada uji dinamis di perangkat/emulator** (lihat
`docs/evidence.md` bagian keterbatasan).

## Ringkasan

| Status | Jumlah |
|---|---|
| Temuan diperbaiki Minggu 15 | 6 (SEC-001 s.d. SEC-006) |
| Risiko diterima (terdokumentasi) | 7 (R1 s.d. R7 di `risk-register.md`) |
| Temuan terbuka yang butuh backend/produksi | 2 (R1 pinning, R2 signing) |

Setiap perbaikan punya bukti sebelum/sesudah berupa teks terminal, bukan
tangkapan layar.

---

## SEC-001 - `TokenStore.clear()` menghapus semua data secure storage

| Field | Isi |
|---|---|
| Kategori OWASP | M9 Insecure Data Storage, M1 Improper Credential Usage |
| Lokasi | `lib/infrastructure/storage/token_store.dart` |
| Severity | **Tinggi** |
| Status | **Diperbaiki** |

**Temuan.** `clear()` memakai `_storage.deleteAll()`. Karena API key AI
(`ai_api_key`), tanggal kuota (`ai_quota_date`), dan penghitung kuota
(`ai_quota_count`) berada di secure storage yang sama, logout menghapus
konfigurasi pengguna dan mereset kuota harian.

**Bukti sebelum** (kode lama dikembalikan sementara, lalu `flutter test`):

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

**Perbaikan.** Hapus per kunci (`access_token`, `refresh_token`) saja.

**Bukti sesudah:**

```
$ flutter test test/token_store_clear_test.dart
00:00 +0: logout menghapus token sesi
00:00 +1: logout tidak menghapus API key AI pengguna
00:00 +2: logout tidak mereset kuota AI harian
00:00 +3: logout tetap membersihkan token walau kuota tersimpan
00:00 +4: All tests passed!
```

**Verifikasi.** `test/token_store_clear_test.dart` (4 kasus, termasuk dua kasus
negatif: API key dan kuota harus bertahan setelah logout).

**Catatan.** Test ini memakai `FlutterSecureStorage.setMockInitialValues({})`,
yaitu implementasi in-memory dari paket. Test membuktikan cakupan kunci yang
dihapus, bukan perilaku Keystore di perangkat.

---

## SEC-002 - Token FCM tampil di layar dan masking terlalu lebar

| Field | Isi |
|---|---|
| Kategori OWASP | M1 Improper Credential Usage, M6 Inadequate Privacy Controls |
| Lokasi | `lib/core/format.dart`, `lib/features/home/presentation/pages/home_page.dart` |
| Severity | Sedang |
| Status | **Diperbaiki** |

**Temuan.** `maskToken` menampilkan 12 karakter pertama token, dan tile
"FCM token (debug)" selalu dirender, termasuk pada build release. Token FCM
adalah kredensial pengiriman notifikasi; 12 karakter awal mempermudah
identifikasi token pada screenshot atau rekaman layar.

**Bukti sebelum.** Test lama menuntut 12 karakter tampil:

```
test('token panjang dipotong 12 karakter', () {
  expect(maskToken('abcdefghijklmnop'), 'abcdefghijkl...');
});
```

**Perbaikan.** Tampilkan 4 karakter terakhir (`...mnop`), token pendek menjadi
`****`, dan tile token hanya ada bila `kDebugMode`.

**Bukti sesudah:**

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

**Verifikasi.** `test/format_test.dart` grup `maskToken (SEC-002)`, termasuk
assertion negatif `isNot(contains('abcdefghijkl'))`.

---

## SEC-003 - Backup aktif dan cleartext traffic diizinkan

| Field | Isi |
|---|---|
| Kategori OWASP | M8 Security Misconfiguration, M5 Insecure Communication |
| Lokasi | `android/app/src/main/AndroidManifest.xml`, `res/xml/network_security_config.xml` |
| Severity | **Tinggi** |
| Status | **Diperbaiki** |

**Temuan.** Manifest tidak menetapkan `allowBackup`, sehingga data aplikasi
(termasuk cache Hive dan preferensi) dapat ikut cloud backup/adb backup. Tidak
ada `usesCleartextTraffic` maupun network security config, sehingga Android
mengizinkan HTTP polos.

**Perbaikan.**

```xml
<application
    android:allowBackup="false"
    android:fullBackupContent="false"
    android:usesCleartextTraffic="false"
    android:networkSecurityConfig="@xml/network_security_config">
```

`res/xml/network_security_config.xml` menolak cleartext pada `base-config` dan
hanya memercayai CA sistem.

**Verifikasi.** Perubahan ini tidak dapat diuji dengan `flutter test`; bukti
yang dipakai adalah (a) isi manifest, (b) build release yang tetap berhasil
sehingga resource XML valid, dan (c) konfigurasi terbaca di build. Lihat
`docs/evidence.md` bagian 4.

**Keterbatasan.** Tanpa perangkat, `adb shell dumpsys package` dan
`aapt dump xmltree` tidak dijalankan. Verifikasi runtime (backup benar-benar
gagal, HTTP ditolak) menunggu build di perangkat.

---

## SEC-004 - Log debug aktif di release dan tidak meredaksi

| Field | Isi |
|---|---|
| Kategori OWASP | M1 Improper Credential Usage, M6 Inadequate Privacy Controls |
| Lokasi | `lib/core/logging/safe_log.dart` (baru), `push_providers.dart`, `fcm_push_repository.dart`, `hive_announcement_cache.dart` |
| Severity | **Tinggi** |
| Status | **Diperbaiki** |

**Temuan.** Delapan pemanggilan `debugPrint` tersebar di jalur push dan cache.
Pesan `PUSH setup error: $e` dapat memuat objek exception yang membawa token,
dan `debugPrint` tetap mencetak pada build release bila tidak dijaga
`kDebugMode`.

**Bukti sebelum.**

```
$ grep -rn "debugPrint" lib
lib/features/announcements/data/hive_announcement_cache.dart:21:      debugPrint('CACHE gagal membuka Hive: $e');
lib/features/announcements/data/hive_announcement_cache.dart:45:      debugPrint('CACHE gagal membaca: $e');
lib/features/announcements/data/hive_announcement_cache.dart:61:      debugPrint('CACHE gagal menulis: $e');
lib/features/notifications/data/fcm_push_repository.dart:12:  debugPrint('BG message: ${message.messageId}');
lib/features/notifications/presentation/providers/push_providers.dart:45:        debugPrint('PUSH token diterima (${event.token.length} karakter)');
lib/features/notifications/presentation/providers/push_providers.dart:49:          debugPrint('PUSH POST /devices berhasil');
lib/features/notifications/presentation/providers/push_providers.dart:51:          debugPrint('PUSH POST /devices gagal: ${failure.message}');
lib/features/notifications/presentation/providers/push_providers.dart:55:          debugPrint('PUSH setup error: $e\n$st'),
```

**Perbaikan.** `safeLog()` hanya menulis bila `kDebugMode` dan selalu melewati
`redactSensitive()`: bearer token, email, pasangan `key=value` sensitif
(`token`, `api_key`, `secret`, `password`, `authorization`, ...), dan string
opaque 24+ karakter disamarkan. Semua pemanggilan `debugPrint` di jalur
tersebut diganti `safeLog`.

**Bukti sesudah.**

```
$ grep -rn "debugPrint" lib
lib\core\logging\safe_log.dart:35:/// `debugPrint` biasa tetap menulis pada build release bila dipanggil tanpa
```

(satu-satunya hasil adalah komentar dokumentasi, bukan pemanggilan)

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

**Verifikasi.** `test/safe_log_test.dart` (7 kasus, termasuk dua kasus negatif:
pesan tanpa data sensitif dan pesan "panjang token" harus tetap utuh sehingga
redaksi tidak menghapus informasi diagnostik yang sah).

---

## SEC-005 - Base URL API tertanam di kode

| Field | Isi |
|---|---|
| Kategori OWASP | M8 Security Misconfiguration, M1 Improper Credential Usage |
| Lokasi | `lib/core/config/app_config.dart` (baru), `lib/infrastructure/network/api_client.dart` |
| Severity | Rendah |
| Status | **Diperbaiki** |

**Temuan.** `buildApiClient` menanam `baseUrl: 'https://example-campus-api.test'`.
Perubahan endpoint per environment menuntut edit kode, sehingga rawan salah
kirim ke produksi dan tidak ada jaminan skema HTTPS.

**Perbaikan.** `AppConfig.apiBaseUrl` dari `String.fromEnvironment('API_BASE_URL')`
dengan `hasSecureApiBaseUrl` sebagai pemeriksaan skema. Nilai tetap bukan
rahasia (jobsheet: `--dart-define` untuk konfigurasi, bukan secret).

**Bukti sesudah.**

```
$ flutter test test/app_config_test.dart
+0: base URL memakai HTTPS
+1: base URL tidak berakhir dengan garis miring
+2: base URL tidak memuat nilai rahasia
+3: All tests passed!
```

Build CI memakai `--dart-define=API_BASE_URL=https://example-campus-api.test`.

---

## SEC-006 - Binary tidak diobfuscate dan material signing tidak dijaga

| Field | Isi |
|---|---|
| Kategori OWASP | M7 Insufficient Binary Protections, M2 Inadequate Supply Chain |
| Lokasi | `.gitignore`, `.github/workflows/flutter-ci-week15.yml` |
| Severity | **Tinggi** |
| Status | **Diperbaiki sebagian** (obfuscation + gerbang secret; signing release tetap terbuka, lihat R2) |

**Temuan.** Build release Minggu 14 dijalankan tanpa `--obfuscate`, sehingga
nama kelas/fungsi terbaca dari binary. `.gitignore` belum memuat `*.jks`,
`key.properties`, atau `.env`, dan CI tidak punya gerbang untuk menolak berkas
rahasia.

**Perbaikan.**

1. `.gitignore` menambah `*.jks`, `*.keystore`, `key.properties`, `.env`,
   `.env.*`, `secrets.json`.
2. CI week15: `flutter build apk --release --obfuscate --split-debug-info=build/symbols`
   dan langkah `Secret hygiene gate` yang gagal bila ada berkas rahasia
   ter-commit.

**Bukti sesudah.**

```
$ git ls-files | grep -E '(^|/)(key\.properties|.*\.jks|.*\.keystore|\.env(\..*)?)$'
(tidak ada output)
```

Build ter-obfuscate berhasil; folder `build/symbols` berisi tiga berkas simbol
(`app.android-arm.symbols`, `app.android-arm64.symbols`,
`app.android-x64.symbols`). Output lengkap: `docs/evidence.md` bagian 4.

**Bukti obfuscation bekerja** (nama kelas Dart di `lib/arm64-v8a/libapp.so`,
Minggu 14 tanpa obfuscation vs Minggu 15 dengan obfuscation):

```
GroqChatRepository           week14=2 week15=0
TokenStore                   week14=1 week15=0
SecureUsageQuotaRepository   week14=1 week15=0
AuthRepositoryImpl           week14=1 week15=0
```

Total kecocokan kata `Repository`: `week14=31`, `week15=1`. Satu sisa itu adalah
teks pesan `pushRepositoryProvider harus di-override di ProviderScope
(main.dart)`, bukan nama simbol.

**Keterbatasan.** Obfuscation menyulitkan pembacaan simbol, bukan enkripsi.
String yang memang ada di kode (mis. teks UI) tetap dapat diekstrak.

---

## Pemeriksaan statis tambahan

### Pencarian nilai sensitif di kode

```
$ grep -RIn --exclude-dir=build --exclude-dir=.dart_tool \
    -E "(api[_-]?key|secret|password|token)" lib | wc -l
70
```

70 baris adalah **false positive yang sudah ditinjau manual**: seluruhnya berupa
nama variabel, nama kunci secure storage, dokumentasi, atau pola redaksi
(`sensitive_data.dart`, `safe_log.dart`). Tidak ada nilai rahasia literal.

Pemeriksaan yang menyaring hanya nilai literal:

```
$ grep -RIn --exclude-dir=build --exclude-dir=.dart_tool \
    -E "(api[_-]?key|secret|password|token)\s*[:=]\s*['\"][^'\"]{6,}" lib
(tidak ada output)
```

### Dependensi

```
$ flutter pub outdated
46 packages have newer versions incompatible with dependency constraints.
```

Tidak ada paket yang ditinggalkan tanpa pemeliharaan pada jalur keamanan
(`flutter_secure_storage 11.2.0`, `firebase_*`, `dio 5.11.1`). Pembaruan besar
(Riverpod 3, go_router 18, firebase_core 5) berisiko merusak fitur dan dipilih
untuk ditunda; dicatat sebagai R7.

## Yang sengaja tidak diubah

| Hal | Alasan |
|---|---|
| Kriptografi sendiri untuk token | Jangan menulis kripto buatan sendiri; Keystore/Keychain + TLS platform sudah memadai (M10) |
| Cache Hive pengumuman | Data publik/internal, dapat direkonstruksi dari API; mengenkripsinya menambah biaya tanpa manfaat nyata |
| `FLAG_SECURE` pada semua layar | Aplikasi hanya menampilkan data publik; `FLAG_SECURE` menghalangi screenshot yang justru dipakai untuk laporan bug beta |
| Validasi input sisi server | Backend di luar repositori ini; klien hanya memvalidasi untuk UX |
