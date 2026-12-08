# Risk Register - Campus Notify (Minggu 15)

Skala: Kemungkinan (Rendah/Sedang/Tinggi) x Dampak (Rendah/Sedang/Tinggi).
Status: `Diperbaiki` = kontrol sudah diterapkan dan diverifikasi;
`Diterima` = risiko diketahui, tidak diperbaiki pada Minggu 15, dengan alasan;
`Terbuka` = butuh pekerjaan yang belum bisa dilakukan di lingkungan ini.

## 1. Risiko yang sudah ditangani

| ID | Risiko | Sebelum | Kontrol | Verifikasi | Status |
|---|---|---|---|---|---|
| SEC-001 | Logout menghapus API key AI dan kuota pengguna | Tinggi x Sedang | `TokenStore.clear()` hanya menghapus `access_token` dan `refresh_token` | `test/token_store_clear_test.dart` (4 kasus; 3 gagal pada kode lama) | Diperbaiki |
| SEC-002 | Token FCM terbaca sebagian di layar dan tetap tampil di release | Sedang x Sedang | Masking 4 karakter terakhir; tile token hanya `kDebugMode` | `test/format_test.dart` grup `maskToken (SEC-002)` | Diperbaiki |
| SEC-003 | Backup dan cleartext traffic aktif | Sedang x Tinggi | `allowBackup=false`, `fullBackupContent=false`, `usesCleartextTraffic=false`, `network_security_config` | Manifest + build release berhasil (XML valid) | Diperbaiki (runtime belum diuji) |
| SEC-004 | Log release memuat token/PII | Sedang x Tinggi | `safeLog` + `redactSensitive`, semua `debugPrint` sensitif diganti | `test/safe_log_test.dart` (7 kasus); `grep debugPrint lib` hanya menyisakan komentar | Diperbaiki |
| SEC-005 | Base URL tertanam di kode | Rendah x Sedang | `AppConfig.apiBaseUrl` dari `--dart-define`, wajib HTTPS | `test/app_config_test.dart` | Diperbaiki |
| SEC-006 | Binary tanpa obfuscation; material signing tidak dijaga | Tinggi x Sedang | `--obfuscate --split-debug-info=build/symbols` di CI; `.gitignore` + `Secret hygiene gate` | `git ls-files` bersih; build ter-obfuscate berhasil | Diperbaiki |

## 2. Risiko sisa yang diterima

| ID | Risiko | Kemungkinan | Dampak | Justifikasi penerimaan | Rencana |
|---|---|---|---|---|---|
| R1 | **Tidak ada certificate pinning.** MITM dengan CA yang dipercaya sistem masih mungkin terjadi | Rendah | Tinggi | Pin butuh CA stabil milik backend. Project ini memakai API contoh (`example-campus-api.test`) dan Groq; mem-pin domain pihak ketiga yang tidak dikendalikan justru melanggar panduan jobsheet. TLS + penolakan cleartext sudah aktif | Pasang pin saat backend kampus menyediakan CA tetap; sediakan backup pin dan rencana rotasi |
| R2 | **Signing release memakai kunci debug** | Tinggi | Tinggi | Keystore produksi dan kredensialnya tidak boleh dibuat di mesin kerja ini maupun di-commit. Belum ada akses Play Console | Buat keystore di mesin terpisah, simpan `key.properties` di CI secret, lalu ulangi build |
| R3 | **Tidak ada uji dinamis** (storage, jaringan, log) di perangkat | Sedang | Sedang | Permintaan pemilik project: tidak memakai perangkat/emulator agar penyimpanan tidak penuh. Semua verifikasi memakai `flutter analyze` + unit test | Jalankan `adb shell run-as` dan uji HTTP ditolak pada build debug di perangkat uji |
| R4 | **Otorisasi hanya dapat diuji dengan backend nyata.** Login masih memakai `AuthRemoteDataSource` mock | Sedang | Tinggi | Backend kampus di luar repositori; menguji IDOR/401 butuh server | Uji negatif 401/403 dan akses objek milik pengguna lain saat backend tersedia |
| R5 | **Cache Hive pengumuman tidak dienkripsi** | Rendah | Rendah | Isi pengumuman bersifat publik/internal dan dapat direkonstruksi dari API; enkripsi menambah biaya tanpa manfaat nyata. Backup sudah dimatikan sehingga jalur ekstraksi utama tertutup | Enkripsi bila kelak cache memuat data akademik pribadi |
| R6 | **`FLAG_SECURE` tidak dipasang** | Sedang | Rendah | Tidak ada layar yang menampilkan token/kredensial pada build release (tile token hanya debug). `FLAG_SECURE` menghalangi screenshot yang dibutuhkan untuk laporan bug beta | Pasang pada layar sensitif bila fitur baru menampilkan data pribadi |
| R7 | **46 paket dependensi tertinggal versi mayor** (Riverpod 3, go_router 18, firebase_core 5, dsb.) | Sedang | Sedang | Pembaruan mayor berisiko merusak fitur yang sudah lulus test pada Minggu 12-14, dan tidak ada waktu regresi di minggu ini. Tidak ada paket jalur keamanan yang ditinggalkan | Jadwalkan pembaruan bertahap per paket dengan regresi penuh |

## 3. Temuan terbuka yang butuh lingkungan lain

| ID | Butuh | Blokir karena | Langkah berikutnya |
|---|---|---|---|
| R2 | Keystore release + akses Play Console | Kredensial tidak tersedia; tidak boleh dibuat sembarangan | Buat keystore, simpan di CI secret, verifikasi `apksigner verify` |
| R3 | Perangkat/emulator | Permintaan pemilik project | Uji `run-as`, `dumpsys package`, dan koneksi HTTP ke host uji |
| R4 | Backend nyata | Repo hanya berisi klien | Siapkan endpoint uji, jalankan uji negatif otorisasi |
| R1 | CA backend | API contoh, bukan milik institusi | Pin setelah CA tersedia |

## 4. Ringkasan keputusan

- Enam temuan dengan prioritas tinggi/sedang **diperbaiki dan diuji** pada Minggu 15.
- Tujuh risiko **diterima secara eksplisit** dengan alasan teknis atau
  keterbatasan lingkungan, bukan karena terlewat.
- Dua risiko (R1 pinning, R2 signing) tetap **terbuka** dan harus ditutup
  sebelum distribusi nyata ke pengguna.
- Tidak ada risiko yang diterima tanpa catatan; setiap penerimaan menyebut
  rencana penutupnya.
