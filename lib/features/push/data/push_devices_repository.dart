import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/networking/api_client.dart';

/// This phone on the server, so pushes for the signed-in player reach it.
class PushDevicesRepository {
  PushDevicesRepository(this._api);
  final ApiClient _api;

  /// Save (or refresh) this phone and the language pushes are written in.
  Future<void> register({required String token, required String platform, required String language}) =>
      _api.request('/notifications/devices', method: 'POST', data: {'token': token, 'platform': platform, 'language': language});

  /// Signing out: this phone stops getting the player's pushes.
  Future<void> remove(String token) => _api.request('/notifications/devices', method: 'DELETE', data: {'token': token});
}

final pushDevicesRepositoryProvider = Provider<PushDevicesRepository>((ref) => PushDevicesRepository(ref.watch(apiClientProvider)));
