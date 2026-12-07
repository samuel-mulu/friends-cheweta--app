import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/features/match/application/match_net_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Four small bars: how good a player's connection is. Green when good,
/// amber when slow, red when poor; all dim when offline.
class SignalBars extends StatelessWidget {
  const SignalBars({super.key, required this.signal, this.height = 10});
  final NetSignal signal;
  final double height;

  static const _amber = Color(0xFFF5A524);

  static String describe(NetSignal signal) => !signal.online
      ? appL10n.signalOffline
      : switch (signal.bars) {
          4 => appL10n.signalStrong,
          3 => appL10n.signalGood,
          2 => appL10n.signalSlow,
          _ => appL10n.signalPoor,
        };

  @override
  Widget build(BuildContext context) {
    final bars = signal.online ? signal.bars : 0;
    final on = switch (bars) {
      >= 3 => AppColors.live,
      2 => _amber,
      _ => AppColors.danger,
    };
    final off = Colors.white.withValues(alpha: 0.22);
    final width = height * 0.32;
    return Semantics(
      label: describe(signal),
      excludeSemantics: true,
      child: Tooltip(
        message: describe(signal),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 4; i++)
            Container(
              width: width,
              height: height,
              margin: EdgeInsets.only(left: i == 0 ? 0 : width * 0.45),
              decoration: BoxDecoration(
                color: i < bars ? on : off,
                borderRadius: BorderRadius.circular(width),
              ),
            ),
        ]),
      ),
    );
  }
}

/// [userId]'s bars in the match on screen; nothing until they are known (bots
/// never show any).
class PlayerSignal extends ConsumerWidget {
  const PlayerSignal({super.key, required this.userId, this.height = 10});
  final String? userId;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;
    if (id == null) return const SizedBox.shrink();
    final signal = ref.watch(matchNetProvider.select((players) => players[id]));
    return signal == null ? const SizedBox.shrink() : SignalBars(signal: signal, height: height);
  }
}
