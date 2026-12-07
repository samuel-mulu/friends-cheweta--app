import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/features/match/application/match_voice_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Top-bar voice pill: my mic (left half) and "mute everyone" (right half).
/// Nothing shows when the match has no voice.
class VoicePill extends ConsumerWidget {
  const VoicePill({super.key, this.gap = 8});

  /// Space before the pill (the top bar's gap).
  final double gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voice = ref.watch(matchVoiceProvider);
    final controller = ref.read(matchVoiceProvider.notifier);
    ref.listen(matchVoiceProvider.select((s) => s.error), (_, error) {
      if (error == null) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
      controller.clearError();
    });
    if (!voice.available) return const SizedBox.shrink();

    Widget half({required IconData icon, required String tooltip, required VoidCallback? onTap, Color color = Colors.white}) => Tooltip(
          message: tooltip,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
            child: SizedBox(width: 38, height: 40, child: Icon(icon, size: 18, color: color)),
          ),
        );

    final Widget body = switch (voice.status) {
      VoiceStatus.connecting => const SizedBox(
          width: 44,
          height: 40,
          child: Center(child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))),
        ),
      VoiceStatus.failed => half(icon: Icons.mic_off_rounded, tooltip: context.l10n.voiceLost, onTap: controller.retry, color: AppColors.dangerSoft),
      _ => Row(mainAxisSize: MainAxisSize.min, children: [
          if (voice.canSpeak)
            half(
              icon: voice.micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
              tooltip: voice.micOn ? context.l10n.micTurnOff : context.l10n.micTurnOn,
              onTap: controller.toggleMic,
              color: voice.micOn ? AppColors.liveSoft : Colors.white,
            ),
          half(
            icon: voice.allMuted ? Icons.headset_off_rounded : Icons.headset_rounded,
            tooltip: voice.allMuted ? context.l10n.hearEveryone : context.l10n.muteEveryone,
            onTap: controller.toggleMuteAll,
            color: voice.allMuted ? AppColors.dangerSoft : Colors.white,
          ),
        ]),
    };

    return Padding(
      padding: EdgeInsets.only(left: gap),
      child: Semantics(
        container: true,
        label: context.l10n.voiceChat,
        child: Material(
          color: Colors.black.withValues(alpha: 0.32),
          shape: StadiumBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.14))),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: body),
        ),
      ),
    );
  }
}

/// A player's voice mark next to their name: green while they talk, a muted
/// speaker when I muted them. Tapping it mutes / unmutes them (my own mark
/// turns my mic on and off). Nothing shows when the match has no voice.
class PlayerVoice extends ConsumerWidget {
  const PlayerVoice({super.key, required this.userId, required this.isMe, this.size = 14});
  final String? userId;
  final bool isMe;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;
    final voice = ref.watch(matchVoiceProvider);
    if (id == null || voice.status != VoiceStatus.live) return const SizedBox.shrink();
    final controller = ref.read(matchVoiceProvider.notifier);
    final talking = voice.speaking.contains(id);

    final IconData icon;
    final Color color;
    final String label;
    final VoidCallback? onTap;
    if (isMe) {
      if (!voice.canSpeak) return const SizedBox.shrink();
      icon = voice.micOn ? (talking ? Icons.graphic_eq_rounded : Icons.mic_rounded) : Icons.mic_off_rounded;
      color = voice.micOn ? AppColors.liveSoft : Colors.white.withValues(alpha: 0.5);
      label = voice.micOn ? context.l10n.micIsOn : context.l10n.micIsOff;
      onTap = controller.toggleMic;
    } else {
      final hears = voice.hears(id);
      icon = !hears ? Icons.volume_off_rounded : (talking ? Icons.graphic_eq_rounded : Icons.volume_up_rounded);
      color = !hears ? AppColors.dangerSoft : (talking ? AppColors.liveSoft : Colors.white.withValues(alpha: 0.5));
      label = !hears ? context.l10n.voiceMutedPlayer : (talking ? context.l10n.voiceTalking : context.l10n.voiceTapMute);
      onTap = voice.allMuted ? null : () => controller.toggleMute(id);
    }
    return Semantics(
      button: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        // A comfortable tap target around a small icon.
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: Icon(icon, key: ValueKey(icon), size: size, color: color),
          ),
        ),
      ),
    );
  }
}
