import 'package:friends_game_app/core/utils/phone_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/l10n/language_sheet.dart';
import 'package:friends_game_app/core/l10n/locale_controller.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_motion.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/theme/theme_controller.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:friends_game_app/features/chat/presentation/widgets/messages_button.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The sidebar (a drawer on phones, fixed at the side on wide screens):
/// who I am (with a light/dark switch), where to go, and Log out at the foot.
class AppSidebar extends ConsumerWidget {
  const AppSidebar({super.key, required this.selectedIndex, required this.onDestinationSelected});

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const width = 304.0;

  /// Where each destination index goes (the shell's branches, in order).
  static const paths = ['/home', '/wallet', '/history', '/notifications', '/profile'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final user = ref.watch(authControllerProvider).user;
    final unread = ref.watch(notificationsControllerProvider.select((state) => state.unreadCount));
    final messages = ref.watch(messagesUnreadCountProvider);

    String? badge(int count) => count > 0 ? (count > 99 ? '99+' : '$count') : null;
    final dark = theme.brightness == Brightness.dark;

    return SizedBox(
      width: width,
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Row(children: [
              PlayerAvatar(name: user?.fullName ?? context.l10n.commonPlayer, size: 48, ring: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user?.fullName ?? context.l10n.commonPlayer, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                  if (user != null) Text(formatPhone(user.phoneNumber), style: theme.textTheme.bodySmall),
                ]),
              ),
              // Light or dark, one tap: the icon shows the look it switches to.
              IconButton(
                tooltip: dark ? context.l10n.themeLight : context.l10n.themeDark,
                onPressed: () => ref.read(themeModeProvider.notifier).setMode(dark ? ThemeMode.light : ThemeMode.dark),
                style: IconButton.styleFrom(backgroundColor: palette.surfaceAlt),
                icon: AnimatedSwitcher(
                  duration: AppMotion.state,
                  child: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, key: ValueKey(dark), size: 22, color: theme.colorScheme.onSurface),
                ),
              ),
            ]),
          ),
          Divider(color: palette.surfaceAlt),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
              _GroupLabel(context.l10n.navPlay),
              _NavTile(
                  icon: Icons.sports_esports_outlined,
                  selectedIcon: Icons.sports_esports_rounded,
                  label: context.l10n.navGames,
                  selected: selectedIndex == 0,
                  onTap: () => onDestinationSelected(0)),
              _NavTile(
                  icon: Icons.history_rounded,
                  selectedIcon: Icons.history_rounded,
                  label: context.l10n.navMatchHistory,
                  selected: selectedIndex == 2,
                  onTap: () => onDestinationSelected(2)),
              _GroupLabel(context.l10n.navInbox),
              _NavTile(
                icon: Icons.notifications_none_rounded,
                selectedIcon: Icons.notifications_rounded,
                label: context.l10n.navAlerts,
                selected: selectedIndex == 3,
                badge: badge(unread),
                onTap: () => onDestinationSelected(3),
              ),
              _NavTile(
                icon: Icons.chat_bubble_outline_rounded,
                selectedIcon: Icons.chat_bubble_rounded,
                label: context.l10n.navMessages,
                selected: false,
                badge: badge(messages),
                onTap: () {
                  final router = GoRouter.of(context);
                  if (Scaffold.maybeOf(context)?.isDrawerOpen == true) Navigator.of(context).pop();
                  router.push('/messages');
                },
              ),
              _GroupLabel(context.l10n.navAccount),
              _NavTile(
                  icon: Icons.account_balance_wallet_outlined,
                  selectedIcon: Icons.account_balance_wallet_rounded,
                  label: context.l10n.navWallet,
                  selected: selectedIndex == 1,
                  onTap: () => onDestinationSelected(1)),
              _NavTile(
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  label: context.l10n.navProfile,
                  selected: selectedIndex == 4,
                  onTap: () => onDestinationSelected(4)),
              _NavTile(
                icon: Icons.language_rounded,
                selectedIcon: Icons.language_rounded,
                label: '${context.l10n.languageTitle} · ${ref.watch(localeProvider).nativeName}',
                selected: false,
                onTap: () => showLanguageSheet(context),
              ),
              _GroupLabel(context.l10n.navLobby),
              const _AutoMatchTile(),
              const SizedBox(height: 8),
            ]),
          ),
          Divider(color: palette.surfaceAlt),
          // Log out: last, apart from everything else.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: _NavTile(
              icon: Icons.logout_rounded,
              selectedIcon: Icons.logout_rounded,
              label: context.l10n.signOut,
              selected: false,
              tint: theme.colorScheme.error,
              onTap: () {
                if (Scaffold.maybeOf(context)?.isDrawerOpen == true) Navigator.of(context).pop();
                ref.read(authControllerProvider.notifier).logout();
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// A small caps heading over one group of the sidebar.
class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: Text(
            label.toUpperCase(),
            style: AppType.ui(size: 11.5, weight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurfaceVariant).copyWith(letterSpacing: 1.2),
          ),
        ),
      );
}

/// Auto-match on or off: when I get ready, start with the next player ready
/// at the same terms (3–4 player rooms and Karta tables always fill by themselves).
class _AutoMatchTile extends ConsumerWidget {
  const _AutoMatchTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final on = ref.watch(playerPreferencesProvider.select((prefs) => prefs.autoMatch));
    void toggle(bool value) => ref.read(playerPreferencesProvider.notifier).setAutoMatch(value);
    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => toggle(!on),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
            child: Row(children: [
              Icon(Icons.bolt_rounded, size: 22, color: on ? scheme.primary : scheme.onSurfaceVariant),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.l10n.autoMatchTitle, style: AppType.ui(size: 15.5, weight: FontWeight.w500, color: scheme.onSurface)),
                  Text(context.l10n.autoMatchSubtitle, maxLines: 2, style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              Switch(value: on, onChanged: toggle),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.icon, required this.selectedIcon, required this.label, required this.selected, required this.onTap, this.badge, this.tint});

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  /// Icon and label in this colour (Log out).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        selected: selected,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: AnimatedContainer(
              duration: AppMotion.state,
              curve: AppMotion.curve,
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: selected ? palette.surfaceAlt : Colors.transparent),
              child: Row(children: [
                Icon(selected ? selectedIcon : icon, size: 22, color: tint ?? (selected ? scheme.primary : scheme.onSurfaceVariant)),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: AppType.ui(
                      size: 15.5,
                      weight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: tint ?? (selected ? scheme.onSurface : scheme.onSurfaceVariant),
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    constraints: const BoxConstraints(minWidth: 22),
                    height: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppPalette.of(context).gold, borderRadius: BorderRadius.circular(999)),
                    child: Text(badge!, style: AppType.ui(size: 12, weight: FontWeight.w700, color: AppColors.onGold)),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// 251962520885 -> +251 96 252 0885 (other formats unchanged).
