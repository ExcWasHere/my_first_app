/// Fragmen kunci yang tidak boleh dikirim ke layanan monitoring.
const _sensitiveKeyFragments = <String>[
  'token',
  'email',
  'password',
  'secret',
  'api_key',
  'apikey',
  'authorization',
  'user_id',
  'userid',
  'uid',
  'phone',
  'address',
  'jwt',
  'cookie',
];

/// Batas panjang nilai string yang diterima Firebase Analytics.
const _maxValueLength = 100;

/// Membuang parameter sensitif dan memotong nilai yang terlalu panjang.
///
/// Nilai yang diizinkan hanya `String`, `num`, dan `bool`; tipe lain diubah
/// menjadi `String` agar tidak ada objek kompleks yang ikut terkirim.
Map<String, Object> sanitizeTelemetryParameters(Map<String, Object?> raw) {
  final sanitized = <String, Object>{};
  for (final entry in raw.entries) {
    final key = entry.key;
    final value = entry.value;
    if (value == null) continue;

    final normalized = key.toLowerCase();
    if (_sensitiveKeyFragments.any(normalized.contains)) continue;

    if (value is String) {
      sanitized[key] = value.length <= _maxValueLength
          ? value
          : value.substring(0, _maxValueLength);
    } else if (value is num || value is bool) {
      sanitized[key] = value;
    } else {
      sanitized[key] = value.toString();
    }
  }
  return sanitized;
}
