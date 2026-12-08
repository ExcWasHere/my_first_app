import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Menyimpan token sesi di secure storage (Keystore/Keychain).
///
/// Hanya token sesi yang dikelola di sini. Kunci API pengguna dan kuota AI
/// memakai kunci berbeda, sehingga logout tidak boleh menyentuhnya.
class TokenStore {
  TokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  Future<void> save({required String access, required String refresh}) async {
    await _storage.write(key: _accessKey, value: access);
    await _storage.write(key: _refreshKey, value: refresh);
  }

  Future<String?> readAccess() => _storage.read(key: _accessKey);
  Future<String?> readRefresh() => _storage.read(key: _refreshKey);

  /// Menghapus token sesi saja.
  ///
  /// Sebelumnya memakai `deleteAll()` yang ikut menghapus API key AI dan
  /// penghitung kuota milik pengguna (SEC-001).
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
