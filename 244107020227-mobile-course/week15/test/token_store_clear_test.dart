import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week10/features/chat/data/secure_ai_settings_repository.dart';
import 'package:week10/features/chat/data/secure_usage_quota_repository.dart';
import 'package:week10/infrastructure/storage/token_store.dart';

/// SEC-001: `TokenStore.clear()` sebelumnya memakai `deleteAll()` sehingga
/// logout ikut menghapus API key AI dan penghitung kuota milik pengguna.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('logout menghapus token sesi', () async {
    final store = TokenStore();
    await store.save(access: 'access-1', refresh: 'refresh-1');

    await store.clear();

    expect(await store.readAccess(), isNull);
    expect(await store.readRefresh(), isNull);
  });

  test('logout tidak menghapus API key AI pengguna', () async {
    final store = TokenStore();
    final settings = SecureAiSettingsRepository();
    await store.save(access: 'access-1', refresh: 'refresh-1');
    await settings.saveApiKey('gsk_pengguna_tetap_ada');

    await store.clear();

    expect(await settings.readApiKey(), 'gsk_pengguna_tetap_ada');
  });

  test('logout tidak mereset kuota AI harian', () async {
    final store = TokenStore();
    final quota = SecureUsageQuotaRepository(dailyLimit: 5);
    await store.save(access: 'access-1', refresh: 'refresh-1');
    expect(await quota.tryConsume(), isTrue);
    expect(await quota.remaining(), 4);

    await store.clear();

    expect(await quota.remaining(), 4);
  });

  test('logout tetap membersihkan token walau kuota tersimpan', () async {
    final store = TokenStore();
    final quota = SecureUsageQuotaRepository(dailyLimit: 5);
    await quota.tryConsume();
    await store.save(access: 'access-1', refresh: 'refresh-1');

    await store.clear();

    expect(await store.readAccess(), isNull);
    expect(await quota.remaining(), 4);
  });
}
