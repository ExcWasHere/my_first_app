import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/telemetry/telemetry_event.dart';
import '../../../../core/telemetry/telemetry_providers.dart';

/// Tombol masukan beta.
///
/// Isi masukan hanya ditampilkan di aplikasi; yang dikirim ke Analytics hanya
/// nama event dan nama layar. Teks masukan tidak pernah masuk ke parameter
/// telemetri (lihat `sanitizeTelemetryParameters`).
class BetaFeedbackButton extends ConsumerWidget {
  const BetaFeedbackButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Kirim masukan beta',
      icon: const Icon(Icons.feedback_outlined),
      onPressed: () => _openDialog(context, ref),
    );
  }

  Future<void> _openDialog(BuildContext context, WidgetRef ref) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => const _BetaFeedbackDialog(),
    );
    if (sent != true || !context.mounted) return;

    await ref
        .read(telemetryProvider)
        .logEvent(TelemetryEvent.betaFeedback(screenName: 'home'));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Masukan beta terkirim.')));
  }
}

/// Controller dimiliki dialog agar tidak terpakai setelah di-dispose saat
/// animasi keluar dialog masih berjalan.
class _BetaFeedbackDialog extends StatefulWidget {
  const _BetaFeedbackDialog();

  @override
  State<_BetaFeedbackDialog> createState() => _BetaFeedbackDialogState();
}

class _BetaFeedbackDialogState extends State<_BetaFeedbackDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Masukan beta'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'Tulis masukan untuk versi beta',
          helperText: 'Hanya jumlah kiriman yang dicatat, bukan isinya.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Kirim'),
        ),
      ],
    );
  }
}
