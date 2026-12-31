import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';

/// Whether the first-open setup (language, look, table, options) is behind us.
/// False only on a new install: phones that already use the app skip it.
class SetupController extends Notifier<bool> {
  static const storageKey = 'setup_done';

  /// Anything saved here means the app was used before the setup existed.
  static const _usedBefore = [
    'session_user',
    'app_language',
    'theme_mode',
    'table_scene',
    'sound_enabled',
    'haptics_enabled',
    'ludo_fast_animations',
    'ludo_tokens_to_win',
    'lobby_auto_match',
    'ludo_color',
    'variant_ludo',
    'variant_dama',
    'dama_rules_version',
  ];

  @override
  bool build() {
    final storage = _storage;
    if (storage == null) return true;
    final saved = storage.getBool(storageKey);
    if (saved != null) return saved;
    final done = _usedBefore.any(storage.contains);
    // Written now: choices made in the setup are saved at once, and must not
    // look like earlier use if the app is closed half-way.
    storage.setBool(storageKey, done);
    return done;
  }

  Future<void> finish() async {
    state = true;
    await _storage?.setBool(storageKey, true);
  }

  PreferencesStorage? get _storage {
    try {
      return ref.read(preferencesStorageProvider);
    } catch (_) {
      return null; // not configured (widget tests): no setup
    }
  }
}

final setupDoneProvider = NotifierProvider<SetupController, bool>(SetupController.new);
