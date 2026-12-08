import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week10/core/telemetry/memory_telemetry.dart';
import 'package:week10/core/telemetry/telemetry_providers.dart';
import 'package:week10/features/home/presentation/widgets/beta_feedback_button.dart';

Widget _buildApp(MemoryTelemetry telemetry) {
  return ProviderScope(
    overrides: [telemetryProvider.overrideWithValue(telemetry)],
    child: const MaterialApp(
      home: Scaffold(body: Center(child: BetaFeedbackButton())),
    ),
  );
}

void main() {
  testWidgets('membatalkan dialog tidak mengirim event', (tester) async {
    final telemetry = MemoryTelemetry();
    await tester.pumpWidget(_buildApp(telemetry));

    await tester.tap(find.byTooltip('Kirim masukan beta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(telemetry.events, isEmpty);
  });

  testWidgets('mengirim masukan mencatat beta_feedback_sent tanpa isi teks', (
    tester,
  ) async {
    final telemetry = MemoryTelemetry();
    await tester.pumpWidget(_buildApp(telemetry));

    await tester.tap(find.byTooltip('Kirim masukan beta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'email saya a@b.c');
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();

    expect(telemetry.events, hasLength(1));
    final event = telemetry.events.single;
    expect(event.name, 'beta_feedback_sent');
    expect(event.parameters, {'screen_name': 'home'});
    expect(event.parameters.values, isNot(contains(contains('a@b.c'))));
    expect(find.text('Masukan beta terkirim.'), findsOneWidget);
  });
}
