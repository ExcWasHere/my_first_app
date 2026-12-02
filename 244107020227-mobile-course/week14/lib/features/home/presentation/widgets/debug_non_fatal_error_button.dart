import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/telemetry/telemetry_providers.dart';

/// Mengirim satu error non-fatal buatan ke Crashlytics.
///
/// Dipakai pada langkah verifikasi telemetri: pastikan dashboard menerima
/// laporan dengan versi aplikasi yang benar. Tidak mematikan aplikasi.
class DebugNonFatalErrorButton extends ConsumerWidget {
  const DebugNonFatalErrorButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Kirim error uji non-fatal',
      icon: const Icon(Icons.report_gmailerrorred_outlined),
      onPressed: () async {
        await ref
            .read(telemetryProvider)
            .recordError(
              StateError('Uji error non-fatal Crashlytics (beta)'),
              StackTrace.current,
              reason: 'beta_telemetry_check',
            );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error uji non-fatal dikirim.')),
        );
      },
    );
  }
}
