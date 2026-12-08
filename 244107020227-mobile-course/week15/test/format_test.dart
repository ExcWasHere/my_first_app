import 'package:flutter_test/flutter_test.dart';
import 'package:week10/core/format.dart';

void main() {
  group('routeFromMessage', () {
    test('tanpa route -> home', () {
      expect(routeFromMessage({}), '/');
      expect(routeFromMessage({'route': '   '}), '/');
    });
    test('menambahkan / di depan bila belum ada', () {
      expect(routeFromMessage({'route': ' pengumuman/2 '}), '/pengumuman/2');
    });
    test('route yang sudah diawali / dibiarkan', () {
      expect(routeFromMessage({'route': '/pengumuman/2'}), '/pengumuman/2');
    });
  });

  group('maskToken (SEC-002)', () {
    test('null -> belum ada', () => expect(maskToken(null), 'belum ada'));
    test(
      'string kosong -> belum ada',
      () => expect(maskToken(''), 'belum ada'),
    );

    test('hanya 4 karakter terakhir yang terlihat', () {
      expect(maskToken('abcdefghijklmnop'), '...mnop');
    });

    test('12 karakter pertama tidak lagi ditampilkan', () {
      expect(maskToken('abcdefghijklmnop'), isNot(contains('abcdefghijkl')));
    });

    test('token pendek tidak membocorkan isi', () {
      expect(maskToken('abc'), '****');
    });
  });
}
