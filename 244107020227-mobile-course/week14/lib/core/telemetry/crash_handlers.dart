import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Memasang handler crash sesuai panduan Firebase Crashlytics untuk Flutter.
///
/// Dipanggil setelah `Firebase.initializeApp()` selesai.
void installCrashHandlers() {
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };
}
