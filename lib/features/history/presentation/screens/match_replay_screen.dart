import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/core/widgets/app_error_view.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/history/application/replay_track.dart';
import 'package:friends_game_app/features/history/presentation/controllers/match_history_controller.dart';
import 'package:friends_game_app/features/history/presentation/widgets/replay_stage.dart';
import 'package:friends_game_app/features/match/presentation/widgets/heritage_backdrop.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Watch a finished match again on its own board, like a video. The match is
/// downloaded once; everything after that happens on the phone.
class MatchReplayScreen extends ConsumerWidget {
  const MatchReplayScreen({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(matchReplayTrackProvider(matchId));
    if (track.valueOrNull case final track?) {
      return ReplayPlayer(track: track, me: ref.watch(authControllerProvider.select((auth) => auth.user?.id)));
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.matchTimeline)),
      body: track.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorView(message: context.l10n.timelineLoadFailed, onRetry: () => ref.invalidate(matchReplayProvider(matchId))),
        data: (_) => Center(
          child: EmptyState(icon: Icons.movie_outlined, title: context.l10n.replayGone, message: context.l10n.timelineEmpty),
        ),
      ),
    );
  }
}

/// The board with the video controls under it.
class ReplayPlayer extends ConsumerStatefulWidget {
  const ReplayPlayer({super.key, required this.track, required this.me});
  final ReplayTrack track;
  final String? me;

  @override
  ConsumerState<ReplayPlayer> createState() => _ReplayPlayerState();
}

class _ReplayPlayerState extends ConsumerState<ReplayPlayer> {
  static const _speeds = [1.0, 2.0, 4.0];

  /// A breath between two steps while playing.
  static const _gap = Duration(milliseconds: 200);

  int _index = 0;
  int _epoch = 0;
  bool _playing = false;
  double _speed = 1;
  Timer? _next;
  late final AppLifecycleListener _lifecycle;

  int get _length => widget.track.length;

  @override
  void initState() {
    super.initState();
    // Another app on top: stop, like a video.
    _lifecycle = AppLifecycleListener(onHide: _pause);
    _next = Timer(const Duration(milliseconds: 600), _play);
  }

  @override
  void dispose() {
    _next?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _play() {
    _next?.cancel();
    setState(() {
      _playing = true;
      if (_index == _length) {
        // Watched to the end: again from the start.
        _index = 0;
        _epoch++;
        _next = Timer(const Duration(milliseconds: 500), _advance);
      } else {
        _index++;
      }
    });
  }

  void _pause() {
    _next?.cancel();
    if (_playing) setState(() => _playing = false);
  }

  /// Play the next step, with its animation.
  void _advance() {
    if (!mounted || _index >= _length) return;
    setState(() => _index++);
  }

  void _settled() {
    if (!mounted || !_playing) return;
    if (_index >= _length) {
      setState(() => _playing = false);
    } else {
      _next?.cancel();
      _next = Timer(_gap * (1 / _speed), _advance);
    }
  }

  void _stepForward() {
    _pause();
    _advance();
  }

  /// Show a position at once (back, the ends, the slider).
  void _jump(int index) {
    _pause();
    final to = index.clamp(0, _length);
    if (to == _index) return;
    setState(() {
      _index = to;
      _epoch++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final track = widget.track;
    final base = replayTable(track);
    final soundOn = ref.watch(playerPreferencesProvider.select((p) => p.soundEnabled));
    final (title, table) = switch (track) {
      LudoReplayTrack() => (l.gameLudo, TableGame.ludo),
      DamaReplayTrack() => (l.gameDama, TableGame.dama),
      KartaReplayTrack() => (l.gameKarta, TableGame.karta),
    };

    Widget control(IconData icon, String label, VoidCallback? onTap) =>
        IconButton(icon: Icon(icon), iconSize: 30, tooltip: label, onPressed: onTap, color: Colors.white, disabledColor: Colors.white24);

    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: base,
        body: Stack(children: [
          Positioned.fill(
            child: HeritageBackdrop(
              scene: ref.watch(playerPreferencesProvider.select((p) => p.tableScene)),
              base: base,
              game: table,
            ),
          ),
          SafeArea(
            child: Column(children: [
              SizedBox(
                height: 48,
                child: Row(children: [
                  const SizedBox(width: 4),
                  const BackButton(color: Colors.white),
                  Expanded(
                    child: Text(
                      '$title · ${l.matchTimeline}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    icon: Icon(soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded),
                    tooltip: l.soundTitle,
                    color: Colors.white,
                    onPressed: () => ref.read(playerPreferencesProvider.notifier).setSound(!soundOn),
                  ),
                  const SizedBox(width: 4),
                ]),
              ),
              Expanded(
                child: ReplayStage(track: track, index: _index, epoch: _epoch, speed: _speed, me: widget.me, onSettled: _settled),
              ),
              const SizedBox(height: 6),
              Container(
                color: Color.alphaBlend(Colors.white.withValues(alpha: 0.06), base),
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: Slider(
                          max: _length.toDouble(),
                          value: _index.toDouble(),
                          label: '$_index',
                          activeColor: const Color(0xFFFFC83D),
                          inactiveColor: Colors.white24,
                          onChanged: (value) => _jump(value.round()),
                        ),
                      ),
                    ),
                    Text(
                      '$_index / $_length',
                      style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 8),
                  ]),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    control(Icons.first_page_rounded, l.replayStart, _index == 0 ? null : () => _jump(0)),
                    control(Icons.chevron_left_rounded, l.replayPrevious, _index == 0 ? null : () => _jump(_index - 1)),
                    IconButton.filled(
                      icon: Icon(_playing
                          ? Icons.pause_rounded
                          : _index == _length
                              ? Icons.replay_rounded
                              : Icons.play_arrow_rounded),
                      iconSize: 32,
                      tooltip: _playing ? l.replayPause : l.replayPlay,
                      style: IconButton.styleFrom(backgroundColor: const Color(0xFFFFC83D), foregroundColor: const Color(0xFF0B1120)),
                      onPressed: _playing ? _pause : _play,
                    ),
                    control(Icons.chevron_right_rounded, l.replayNext, _index == _length ? null : _stepForward),
                    control(Icons.last_page_rounded, l.replayEnd, _index == _length ? null : () => _jump(_length)),
                    Tooltip(
                      message: l.replaySpeed,
                      child: TextButton(
                        style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(44, 44), padding: EdgeInsets.zero),
                        onPressed: () => setState(() => _speed = _speeds[(_speeds.indexOf(_speed) + 1) % _speeds.length]),
                        child: Text('${_speed.round()}×', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
