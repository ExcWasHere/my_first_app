# Threat Model - Campus Notify (Minggu 15)

Aplikasi: **Campus Notify** (Flutter, Android release), package `com.example.week6`.
Basis: project Minggu 14 (`week14`, versi `1.0.2+14`), disalin menjadi `week15`
(`1.0.3+15`).

Dokumen ini memakai empat pertanyaan jobsheet: apa yang dilindungi, siapa yang
berpotensi menyalahgunakan, bagaimana jalur serangannya, dan kontrol apa yang
tersedia.

## 1. Aset yang dilindungi

| # | Aset | Lokasi | Klasifikasi | Dampak bila bocor |
|---|---|---|---|---|
| A1 | Access token sesi | `flutter_secure_storage` (`access_token`) | Terbatas | Sesi diambil alih sampai token kedaluwarsa |
| A2 | Refresh token sesi | `flutter_secure_storage` (`refresh_token`) | Terbatas | Sesi dapat diperpanjang terus oleh penyerang |
| A3 | API key Groq milik pengguna | `flutter_secure_storage` (`ai_api_key`) | Terbatas | Kuota/biaya AI pengguna dipakai pihak lain |
| A4 | FCM token perangkat | memori + backend `/devices` | Internal | Notifikasi palsu tertuju ke perangkat tertentu |
| A5 | Kredensial login (email + password) | transit saat login | Terbatas | Pengambilalihan akun |
| A6 | Isi pengumuman kampus | API + cache Hive | Publik/internal | Reputasi institusi bila diubah di perjalanan |
| A7 | Telemetri (crash + analytics) | Firebase | Internal | Profil perilaku pengguna bila memuat PII |
| A8 | Artefak rilis (APK/AAB) | CI + mesin build | Internal | Modifikasi/repackage aplikasi |

## 2. Aktor dan kemampuan

| Aktor | Kemampuan | Aset yang disasar |
|---|---|---|
| Pengguna jahat di perangkat sendiri | Akses penuh ke storage aplikasi bila perangkat di-root | A1, A2, A3, A6 |
| Penyerang jaringan (Wi-Fi publik) | Menyadap/menyisipkan trafik | A5, A1, A2, A6 |
| Penyerang dengan akses fisik singkat | Membaca notifikasi, screenshot, backup | A1, A2, A4, A6 |
| Pihak pada rantai pasok (paket/CI) | Menyisipkan kode atau membaca secret build | A3, A8 |
| Analis binary | Membongkar APK, membaca string dan simbol | A8, A3 (bila tertanam) |

## 3. Jalur serangan dan kontrol

| Jalur | Ancaman konkret | Kontrol yang ada sekarang | Status |
|---|---|---|---|
| Storage lokal | Token dibaca dari file preferensi/backup | `flutter_secure_storage` (Keystore/Keychain) untuk A1-A3 | ada sejak Minggu 12 |
| Storage lokal | `deleteAll()` saat logout menghapus API key & kuota pengguna | `TokenStore.clear()` hanya menghapus dua kunci token (SEC-001) | **ditambahkan Minggu 15** |
| Backup | Data aplikasi ikut diekstrak lewat `adb backup`/cloud backup | `allowBackup="false"`, `fullBackupContent="false"` (SEC-003) | **ditambahkan** |
| Jaringan | Cleartext HTTP disisipi | `usesCleartextTraffic="false"` + `network_security_config` menolak cleartext (SEC-003) | **ditambahkan** |
| Jaringan | MITM dengan sertifikat palsu | TLS sistem tetap aktif; pinning belum dipasang | **risiko diterima** (R1) |
| Log | Token/email/API key tercetak di logcat atau Crashlytics | `safeLog` meredaksi lalu hanya aktif di debug; semua `debugPrint` sensitif diganti (SEC-004) | **ditambahkan** |
| UI | Token perangkat tampil sebagian di layar | Tile token hanya di build debug, masking 4 karakter terakhir (SEC-002) | **ditambahkan** |
| Build | Base URL/konfigurasi tertanam di kode | `AppConfig.apiBaseUrl` dari `--dart-define`, wajib `https://` (SEC-005) | **ditambahkan** |
| Build | Binary mudah dibongkar, simbol terbaca | `--obfuscate --split-debug-info=build/symbols` di CI (SEC-006) | **ditambahkan** |
| Repositori | Keystore/`key.properties`/`.env` ikut ter-commit | entri `.gitignore` + gerbang `Secret hygiene gate` di CI (SEC-006) | **ditambahkan** |
| Telemetri | PII masuk ke Analytics/Crashlytics | `sanitizeTelemetryParameters` (Minggu 14) | ada sejak Minggu 14 |
| Otorisasi | Klien dianggap tepercaya | Semua keputusan akses tetap di server; klien hanya menampilkan | desain |

## 4. Pemetaan OWASP Mobile Top 10 (2024)

| Kode | Relevansi pada project ini | Kondisi awal | Setelah hardening |
|---|---|---|---|
| M1 Improper Credential Usage | Token sesi, API key Groq, token FCM | Secure storage sudah dipakai; token FCM tampil 12 karakter di layar; `debugPrint` aktif di release | Masking 4 karakter, tile token hanya debug, log diredaksi |
| M2 Inadequate Supply Chain | 46 paket usang, plugin Firebase/Groq | Tidak ada audit di CI | Dicatat sebagai risiko diterima (R7); `flutter pub outdated` masuk rutin |
| M3 Insecure Auth/Authorization | Login mock, otorisasi hanya di server nyata | Tidak dapat diuji tanpa backend | Risiko diterima (R4) |
| M4 Insufficient Input Validation | Input login, payload chat | Validasi klien ada (`Login` use case) | Tidak berubah; validasi server di luar kendali |
| M5 Insecure Communication | Semua trafik harus TLS | Tidak ada konfigurasi jaringan eksplisit | Cleartext ditolak + network security config |
| M6 Inadequate Privacy Controls | Telemetri, cache pengumuman | Sanitasi telemetri ada | Ditambah redaksi log |
| M7 Insufficient Binary Protections | APK release | Tanpa obfuscation | Obfuscate + split debug info di CI |
| M8 Security Misconfiguration | Manifest, backup, debug flag | `allowBackup` default (aktif), cleartext default | Backup mati, cleartext mati, tombol uji hanya debug |
| M9 Insecure Data Storage | Token, API key, cache | Token & API key aman; `clear()` terlalu luas | `clear()` dibatasi; cache pengumuman diklasifikasikan publik |
| M10 Insufficient Cryptography | Kriptografi | Tidak ada kripto buatan sendiri; memakai Keystore/Keychain dan TLS platform | Tidak berubah (keputusan: jangan menambah kripto sendiri) |

## 5. Tingkat risiko awal (sebelum hardening)

Skala: Kemungkinan (Rendah/Sedang/Tinggi) x Dampak (Rendah/Sedang/Tinggi).

| ID | Risiko | Kemungkinan | Dampak | Prioritas |
|---|---|---|---|---|
| T1 | Logout menghapus API key & kuota pengguna | Tinggi (selalu terjadi saat logout) | Sedang | **Tinggi** |
| T2 | Token perangkat terbaca sebagian di layar | Sedang | Sedang | Sedang |
| T3 | Backup membawa data aplikasi keluar perangkat | Sedang | Tinggi | **Tinggi** |
| T4 | Trafik cleartext disisipi di jaringan publik | Rendah (API HTTPS) | Tinggi | Sedang |
| T5 | Token/PII tercetak di log release | Sedang | Tinggi | **Tinggi** |
| T6 | Konfigurasi berubah tanpa jejak build | Rendah | Sedang | Rendah |
| T7 | Binary mudah dianalisis/di-repackage | Tinggi | Sedang | **Tinggi** |
| T8 | Secret build masuk repositori | Rendah | Tinggi | Sedang |

Empat risiko prioritas tinggi (T1, T3, T5, T7) ditangani pada Minggu 15; sisanya
masuk `risk-register.md`.
