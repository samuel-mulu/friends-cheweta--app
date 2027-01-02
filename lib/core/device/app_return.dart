import 'package:flutter/widgets.dart';

/// Tells a real return to the app from a moment without focus (a screenshot,
/// the notification shade): only after the first may something have been missed.
class AppReturn {
  bool _left = false;

  /// Feed every lifecycle change; true when the app is back from the background.
  bool update(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) _left = true;
    if (state != AppLifecycleState.resumed || !_left) return false;
    _left = false;
    return true;
  }
}
