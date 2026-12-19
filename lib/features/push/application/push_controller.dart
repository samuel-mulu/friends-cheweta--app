import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/app/router.dart';
import 'package:friends_game_app/core/l10n/locale_controller.dart';
import 'package:friends_game_app/features/auth/domain/auth_state.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:friends_game_app/features/push/data/push_devices_repository.dart';
import 'package:friends_game_app/features/push/data/push_messaging.dart';
import 'package:friends_game_app/features/push/domain/push_route.dart';

/// Push notifications on this phone. Signed in: asks once to show
/// notifications and saves the phone (in the app's language) on the server.
/// A tapped push opens its screen. Signing out removes the phone.
///
/// The state is whether push works here (false: this build has no Firebase
/// config, or the phone has no push service).
class PushController extends Notifier<bool> {
  String? _token;
  String? _pendingRoute;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  PushMessaging get _messaging => ref.read(pushMessagingProvider);
  bool get _isSignedIn => ref.read(authControllerProvider).status == AuthStatus.authenticated;

  @override
  bool build() {
    ref.onDispose(() {
      for (final subscription in _subscriptions) {
        subscription.cancel();
      }
    });
    ref.listen(authControllerProvider.select((auth) => auth.status), (previous, next) {
      if (next == AuthStatus.authenticated && previous != AuthStatus.authenticated) unawaited(_onSignedIn());
      if (next == AuthStatus.unauthenticated && previous == AuthStatus.authenticated) unawaited(_onSignedOut());
      _openPending();
    });
    ref.listen(splashIntroDoneProvider, (_, __) => _openPending());
    // A new language: the server writes the next pushes in it.
    ref.listen(localeProvider, (previous, next) {
      if (previous != next) unawaited(_register());
    });
    unawaited(_start());
    return false;
  }

  Future<void> _start() async {
    if (!await _messaging.start()) return;
    state = true;
    _subscriptions
      ..add(_messaging.tokenRefreshes.listen((token) {
        _token = token;
        unawaited(_register());
      }))
      ..add(_messaging.opened.listen(_open))
      ..add(_messaging.received.listen(_arrived));
    final launch = await _messaging.launchedFrom();
    if (launch != null) _open(launch);
    if (_isSignedIn) await _onSignedIn();
  }

  Future<void> _onSignedIn() async {
    if (!state) return;
    try {
      // The phone asks only the first time; after that this returns the answer.
      await _messaging.requestPermission();
      _token = await _messaging.token();
      await _register();
    } catch (error) {
      debugPrint('push_setup_failed error=$error');
    }
  }

  Future<void> _register() async {
    final token = _token;
    if (!state || token == null || !_isSignedIn) return;
    try {
      await ref.read(pushDevicesRepositoryProvider).register(token: token, platform: _messaging.platform, language: ref.read(localeProvider).code);
    } catch (error) {
      debugPrint('push_register_failed error=$error');
    }
  }

  /// Log out, while the session still works: the server forgets this phone.
  Future<void> beforeSignOut() async {
    final token = _token;
    if (!state || token == null) return;
    try {
      await ref.read(pushDevicesRepositoryProvider).remove(token).timeout(const Duration(seconds: 3));
    } catch (_) {
      // Offline: the address is dropped below, so pushes to it stop anyway.
    }
  }

  /// Signed out in any way (also a session that ended): drop this phone's
  /// address, so pushes for that account stop reaching it. The next sign-in
  /// gets a new one.
  Future<void> _onSignedOut() async {
    if (!state) return;
    _token = null;
    try {
      await _messaging.deleteToken();
    } catch (error) {
      debugPrint('push_token_delete_failed error=$error');
    }
  }

  void _open(PushData data) {
    final route = pushRoute(data);
    if (route == null) return;
    _pendingRoute = route;
    _openPending();
  }

  /// Opens the tapped push's screen once signed in and past the splash.
  void _openPending() {
    final route = _pendingRoute;
    if (route == null || !_isSignedIn || !ref.read(splashIntroDoneProvider)) return;
    _pendingRoute = null;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => ref.read(routerProvider).push(route))
      ..scheduleFrame();
  }

  void _arrived(PushData data) {
    if (_isSignedIn && pushUpdatesNotifications(data)) unawaited(ref.read(notificationsControllerProvider.notifier).load());
  }
}

final pushControllerProvider = NotifierProvider<PushController, bool>(PushController.new);
