import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Knows whether the app is on screen, and can wait until it is.
class AppForeground {
  static bool get isOnScreen =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  /// Finishes when the app is back on screen (right away if it already is).
  static Future<void> waitUntilOnScreen() {
    if (isOnScreen) return Future.value();
    final done = Completer<void>();
    late final AppLifecycleListener listener;
    listener = AppLifecycleListener(onResume: () {
      listener.dispose();
      if (!done.isCompleted) done.complete();
    });
    return done.future;
  }
}
