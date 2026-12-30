import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/features/history/application/replay_track.dart';
import 'package:friends_game_app/features/history/data/match_history_repository.dart';
import 'package:friends_game_app/features/history/domain/match_history.dart';
import 'package:friends_game_app/l10n/l10n.dart';

class MatchHistoryState {
  const MatchHistoryState({
    this.filters = const MatchFilters(),
    this.items = const [],
    this.loading = false,
    this.loadingMore = false,
    this.nextCursor,
    this.error,
  });
  final MatchFilters filters;
  final List<MatchHistoryItem> items;
  final bool loading;
  final bool loadingMore;
  final String? nextCursor;
  final String? error;

  MatchHistoryState copyWith({List<MatchHistoryItem>? items, bool? loading, bool? loadingMore, String? nextCursor, bool clearCursor = false, String? error, bool clearError = false}) => MatchHistoryState(
        filters: filters,
        items: items ?? this.items,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        nextCursor: clearCursor ? null : nextCursor ?? this.nextCursor,
        error: clearError ? null : error ?? this.error,
      );
}

class MatchHistoryController extends Notifier<MatchHistoryState> {
  /// Only the newest request may answer: an older one could be for other filters.
  int _request = 0;

  @override
  MatchHistoryState build() {
    Future.microtask(load);
    return const MatchHistoryState(loading: true);
  }

  Future<void> setFilters(MatchFilters filters) async {
    if (filters == state.filters) return;
    state = MatchHistoryState(filters: filters, loading: true);
    await load();
  }

  Future<void> load() async {
    final request = ++_request;
    final filters = state.filters;
    state = state.copyWith(loading: true, loadingMore: false, clearError: true, clearCursor: true);
    try {
      final page = await ref.read(matchHistoryRepositoryProvider).mine(filters: filters);
      if (request != _request) return;
      state = MatchHistoryState(filters: filters, items: page.items, nextCursor: page.nextCursor);
    } catch (_) {
      if (request != _request) return;
      state = state.copyWith(loading: false, error: appL10n.historyLoadFailed);
    }
  }

  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.loadingMore) return;
    final request = ++_request;
    final filters = state.filters;
    state = state.copyWith(loadingMore: true, clearError: true);
    try {
      final page = await ref.read(matchHistoryRepositoryProvider).mine(cursor: cursor, filters: filters);
      if (request != _request) return;
      state = MatchHistoryState(filters: filters, items: [...state.items, ...page.items], nextCursor: page.nextCursor);
    } catch (_) {
      if (request != _request) return;
      state = state.copyWith(loadingMore: false, error: appL10n.historyLoadMoreFailed);
    }
  }
}

final matchHistoryControllerProvider = NotifierProvider<MatchHistoryController, MatchHistoryState>(MatchHistoryController.new);

final matchDetailProvider = FutureProvider.family<MatchHistoryItem, String>((ref, id) => ref.watch(matchHistoryRepositoryProvider).getMatch(id));
final matchReplayProvider = FutureProvider.family<MatchReplay, String>((ref, id) => ref.watch(matchHistoryRepositoryProvider).replay(id));

/// The match ready to play back (null: its moves are gone). Kept while the app
/// is open, so watching it again downloads nothing.
final matchReplayTrackProvider =
    FutureProvider.family<ReplayTrack?, String>((ref, id) async => ReplayTrack.from(await ref.watch(matchReplayProvider(id).future)));
