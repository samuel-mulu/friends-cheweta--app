import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What a push carries for the app: its kind and ids (all strings).
typedef PushData = Map<String, String>;

/// The phone's push service, behind a small interface (a fake in tests).
abstract class PushMessaging {
  /// Sets up push. False when this build or phone can't receive pushes
  /// (no google-services.json, no Play services): everything else is then a no-op.
  Future<bool> start();

  /// Asks to show notifications (Android 13+ and iOS ask the player once).
  Future<bool> requestPermission();

  /// This phone's push address, or null when there is none yet.
  Future<String?> token();

  /// Forget this phone's push address (signed out): pushes to it stop.
  Future<void> deleteToken();

  /// A new address for this phone (Firebase rotates them now and then).
  Stream<String> get tokenRefreshes;

  /// A push tapped while the app was running in the background.
  Stream<PushData> get opened;

  /// A push that arrived while the app was open (not shown by the phone).
  Stream<PushData> get received;

  /// The push whose tap launched the app, once.
  Future<PushData?> launchedFrom();

  /// The platform name the server stores.
  String get platform;
}

/// Firebase Cloud Messaging.
class FirebasePushMessaging implements PushMessaging {
  bool? _ready;

  @override
  Future<bool> start() async {
    if (_ready != null) return _ready!;
    if (kIsWeb || !(defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) {
      return _ready = false;
    }
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      return _ready = true;
    } catch (error) {
      debugPrint('push_off reason=firebase_unavailable error=$error');
      return _ready = false;
    }
  }

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized || settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  // The FCM token API: still the default (registration by installation id is
  // an opt-in that turns it off), and what the server sends to.
  @override
  // ignore: deprecated_member_use
  Future<String?> token() => _messaging.getToken();

  @override
  // ignore: deprecated_member_use
  Future<void> deleteToken() => _messaging.deleteToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Stream<PushData> get opened => FirebaseMessaging.onMessageOpenedApp.map(_data);

  @override
  Stream<PushData> get received => FirebaseMessaging.onMessage.map(_data);

  @override
  Future<PushData?> launchedFrom() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _data(message);
  }

  @override
  String get platform => defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  static PushData _data(RemoteMessage message) => {for (final entry in message.data.entries) entry.key: '${entry.value}'};
}

final pushMessagingProvider = Provider<PushMessaging>((ref) => FirebasePushMessaging());
