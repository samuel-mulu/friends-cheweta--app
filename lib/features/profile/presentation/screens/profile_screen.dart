import 'package:friends_game_app/core/utils/phone_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/l10n/language_sheet.dart';
import 'package:friends_game_app/core/l10n/locale_controller.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/theme_controller.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/match/presentation/widgets/heritage_backdrop.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final mode = ref.watch(themeModeProvider);
    final prefs = ref.watch(playerPreferencesProvider);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    Widget divider() => Divider(indent: 56, color: palette.surfaceAlt);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            AppPanel(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                PlayerAvatar(name: auth.user?.fullName ?? context.l10n.commonPlayer, size: 56, ring: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(auth.user?.fullName ?? context.l10n.commonPlayer, style: theme.textTheme.titleLarge),
                    if (auth.user != null) Text(formatPhone(auth.user!.phoneNumber), style: theme.textTheme.bodySmall),
                  ]),
                ),
                if ((auth.user?.status ?? '').isNotEmpty)
                  StatusPill(
                    label: switch (auth.user!.status) {
                      'ACTIVE' => context.l10n.accountStatusActive,
                      'BLOCKED' => context.l10n.accountStatusBlocked,
                      'SUSPENDED' => context.l10n.accountStatusSuspended,
                      final status => status[0] + status.substring(1).toLowerCase(),
                    },
                    tone: auth.user!.status == 'ACTIVE' ? StatusTone.live : StatusTone.muted,
                  ),
              ]),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: context.l10n.profileAppearance),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: ThemeMode.dark, label: Text(context.l10n.themeDark), icon: const Icon(Icons.dark_mode_outlined)),
                ButtonSegment(value: ThemeMode.light, label: Text(context.l10n.themeLight), icon: const Icon(Icons.light_mode_outlined)),
                ButtonSegment(value: ThemeMode.system, label: Text(context.l10n.themeSystem), icon: const Icon(Icons.phone_android_rounded)),
              ],
              selected: {mode},
              onSelectionChanged: (selection) => ref.read(themeModeProvider.notifier).setMode(selection.first),
            ),
            const SizedBox(height: 16),
            AppPanel(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.language_rounded),
                title: Text(context.l10n.languageTitle),
                subtitle: Text(ref.watch(localeProvider).nativeName),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showLanguageSheet(context),
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: context.l10n.navPlay),
            AppPanel(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_outlined),
                  title: Text(context.l10n.soundTitle),
                  subtitle: Text(context.l10n.soundSubtitle),
                  value: prefs.soundEnabled,
                  onChanged: (value) => ref.read(playerPreferencesProvider.notifier).setSound(value),
                ),
                divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration_rounded),
                  title: Text(context.l10n.hapticsTitle),
                  value: prefs.hapticsEnabled,
                  onChanged: (value) => ref.read(playerPreferencesProvider.notifier).setHaptics(value),
                ),
                divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.speed_rounded),
                  title: Text(context.l10n.fastAnimationsTitle),
                  subtitle: Text(context.l10n.fastAnimationsSubtitle),
                  value: prefs.fastAnimations,
                  onChanged: (value) => ref.read(playerPreferencesProvider.notifier).setFastAnimations(value),
                ),
                divider(),
                ListTile(
                  leading: const Icon(Icons.landscape_outlined),
                  title: Text(context.l10n.tableBackgroundTitle),
                  subtitle: Text(prefs.tableScene.nameIn(context.l10n)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showAppSheet<void>(context, builder: (_) => const TableSceneSheet()),
                ),
              ]),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: context.l10n.navAccount),
            AppPanel(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.lock_outline_rounded),
                title: Text(context.l10n.changePassword),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/change-password'),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => ref.read(authControllerProvider.notifier).logout(),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.6), width: 1.5),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: Text(context.l10n.signOut),
            ),
            const SizedBox(height: 16),
            // Asked for by the emojis' licence.
            Text(context.l10n.emojiCredit, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Choose what the game table shows around the board: Ethiopian
/// culture scenes (Buna by default), pictures saved in the app, or the
/// classic dice pattern. Kept on this phone.
class TableSceneSheet extends ConsumerWidget {
  const TableSceneSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(playerPreferencesProvider.select((p) => p.tableScene));
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHeader(title: context.l10n.tableBackgroundTitle, subtitle: context.l10n.tableBackgroundSubtitle),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, box) {
        const gap = 12.0;
        final width = (box.maxWidth - gap) / 2;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final scene in TableScene.values)
            SizedBox(
              width: width,
              child: _ScenePreview(
                scene: scene,
                selected: scene == chosen,
                onTap: () => ref.read(playerPreferencesProvider.notifier).setTableScene(scene),
              ),
            ),
        ]);
      }),
      const SizedBox(height: 12),
      Text(context.l10n.tableBackgroundNote, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
    ]);
  }
}

class _ScenePreview extends StatelessWidget {
  const _ScenePreview({required this.scene, required this.selected, required this.onTap});
  final TableScene scene;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: scene == TableScene.fallback ? '${scene.nameIn(context.l10n)}, ${context.l10n.commonDefault}' : scene.nameIn(context.l10n),
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? palette.gold : palette.border, width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AspectRatio(
              aspectRatio: 0.62,
              child: Stack(fit: StackFit.expand, children: [
                HeritageBackdrop(scene: scene, base: const Color(0xFF0B1120)),
                // Where the board sits, so the preview reads like the game.
                FractionallySizedBox(
                  widthFactor: 0.9,
                  heightFactor: 0.42,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(6)),
                  ),
                ),
                if (selected)
                  Positioned(top: 8, right: 8, child: Icon(Icons.check_circle_rounded, color: palette.gold, size: 22)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(scene.nameIn(context.l10n), maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                if (scene == TableScene.fallback) Text(context.l10n.commonDefault, style: theme.textTheme.bodySmall?.copyWith(color: palette.money)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
