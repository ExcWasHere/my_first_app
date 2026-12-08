import '../routes.dart';

String routeFromMessage(Map<String, dynamic> data) {
  final raw = data['route'];
  final route = raw is String ? raw.trim() : '';
  if (route.isEmpty) return AppRoutes.home;
  return route.startsWith('/') ? route : '/$route';
}

/// Menampilkan token sebagai penanda singkat: hanya 4 karakter terakhir.
///
/// Sebelumnya 12 karakter pertama ditampilkan (SEC-002), cukup untuk
/// mengidentifikasi perangkat tanpa membocorkan sebagian besar token.
String maskToken(String? token, {int visible = 4}) {
  if (token == null || token.isEmpty) return 'belum ada';
  if (token.length <= visible) return '****';
  return '...${token.substring(token.length - visible)}';
}
