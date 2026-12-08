import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_telemetry.dart';
import 'telemetry.dart';

/// Dapat di-override dengan `MemoryTelemetry` pada test/script.
final telemetryProvider = Provider<Telemetry>((ref) => FirebaseTelemetry());
