import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_motion.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/widgets/app_logo.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/chat/presentation/widgets/messages_button.dart';
import 'package:friends_game_app/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:friends_game_app/features/shell/presentation/widgets/app_sidebar.dart';
import 'package:friends_game_app/features/wallet/presentation/widgets/balance_pill.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The frame around every main page: a top bar with the balance always in
/// reach, and the sidebar hidden at the side (on every screen size) until the
/// menu button or an edge swipe opens it.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  bool _drawerOpen = false;

  StatefulNavigationShell get navigationShell => widget.navigationShell;

  void _goToBranch(int index) {
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final index = navigationShell.currentIndex;
    // Phone back: an open sidebar closes first; Wallet, History, Alerts and
    // Profile go back to Home; only Home leaves the app.
    return PopScope(
      canPop: index == 0 || _drawerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goToBranch(0);
      },
      child: Scaffold(
        onDrawerChanged: (open) => setState(() => _drawerOpen = open),
        appBar: index == 0 ? _HomeBar(onAlerts: () => _goToBranch(3)) : _TopBar(index: index, menu: true),
        bottomNavigationBar: _BottomTabs(branch: index, onBranch: _goToBranch),
        drawer: Drawer(
          width: AppSidebar.width,
          child: AppSidebar(
            selectedIndex: index,
            onDestinationSelected: (next) {
              _goToBranch(next);
              Navigator.of(context).pop();
            },
          ),
        ),
        body: navigationShell,
      ),
    );
  }
}

/// Home's top bar: me (the avatar opens the sidebar), a hello, my balance and
/// the alerts bell.
class _HomeBar extends ConsumerWidget implements PreferredSizeWidget {
  const _HomeBar({required this.onAlerts});
  final VoidCallback onAlerts;

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final name = ref.watch(authControllerProvider.select((s) => s.user?.fullName)) ?? context.l10n.commonPlayer;
    final first = name.trim().split(' ').first;
    final unread = ref.watch(notificationsControllerProvider.select((s) => s.unreadCount));
    return AppBar(
      toolbarHeight: 72,
      automaticallyImplyLeading: false,
      titleSpacing: 12,
      title: Row(children: [
        Builder(
          builder: (context) => Tooltip(
            message: context.l10n.navProfile,
            child: Semantics(
              button: true,
              child: InkResponse(
                radius: 26,
                onTap: () => Scaffold.of(context).openDrawer(),
                child: ExcludeSemantics(child: PlayerAvatar(name: name, size: 44, ring: true)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(context.l10n.homeHello, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
            Text(first, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.ui(size: 17, weight: FontWeight.w800, color: theme.colorScheme.onSurface)),
          ]),
        ),
      ]),
      actions: [
        const BalancePill(),
        IconButton(
          tooltip: context.l10n.navAlerts,
          onPressed: onAlerts,
          icon: Badge(
            isLabelVisible: unread > 0,
            smallSize: 8,
            backgroundColor: AppColors.danger,
            child: const Icon(Icons.notifications_none_rounded),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

/// The tabs along the bottom: Games, Messages, Wallet, History. Alerts (the
/// bell) and Profile (the avatar's sidebar) mark none of them.
class _BottomTabs extends ConsumerWidget {
  const _BottomTabs({required this.branch, required this.onBranch});

  /// The shell branch on screen (0 home, 1 wallet, 2 history, 3 alerts, 4 profile).
  final int branch;
  final ValueChanged<int> onBranch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final messages = ref.watch(messagesUnreadCountProvider);
    return Container(
      decoration: BoxDecoration(color: theme.colorScheme.surface, border: Border(top: BorderSide(color: palette.border))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(children: [
            _Tab(icon: Icons.grid_view_rounded, label: context.l10n.navGames, selected: branch == 0, onTap: () => onBranch(0)),
            _Tab(
              icon: Icons.chat_bubble_outline_rounded,
              label: context.l10n.navMessages,
              selected: false,
              badge: messages,
              onTap: () => context.push('/messages'),
            ),
            _Tab(icon: Icons.account_balance_wallet_outlined, label: context.l10n.navWallet, selected: branch == 1, onTap: () => onBranch(1)),
            _Tab(icon: Icons.history_rounded, label: context.l10n.navHistory, selected: branch == 2, onTap: () => onBranch(2)),
          ]),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.icon, required this.label, required this.selected, required this.onTap, this.badge = 0});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final color = selected ? palette.money : theme.colorScheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: badge > 0 ? '$label, $badge' : label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(
              duration: AppMotion.state,
              width: 56,
              height: 30,
              decoration: BoxDecoration(color: selected ? palette.moneyTint : Colors.transparent, borderRadius: BorderRadius.circular(15)),
              child: Badge(
                isLabelVisible: badge > 0,
                label: Text(badge > 99 ? '99+' : '$badge'),
                backgroundColor: AppColors.danger,
                offset: const Offset(10, -2),
                alignment: Alignment.topCenter,
                child: Center(child: Icon(icon, size: 22, color: color)),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.ui(size: 12.5, weight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? theme.colorScheme.onSurface : color),
            ),
          ]),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  const _TopBar({required this.index, required this.menu});
  final int index;

  /// Show the menu button (phones: the sidebar is a drawer).
  final bool menu;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 60,
      automaticallyImplyLeading: false,
      titleSpacing: menu ? 0 : 16,
      leading: menu
          ? Builder(
              builder: (context) => IconButton(
                tooltip: context.l10n.commonMenu,
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded),
              ),
            )
          : null,
      title: index == 0
          ? Semantics(
              header: true,
              label: context.l10n.appTitle,
              child: const ExcludeSemantics(child: AppWordmark(size: 40)),
            )
          : Text(_titleForIndex(context, index)),
      actions: [
        // The wallet page shows the balance itself.
        if (index != 1) const BalancePill(),
        const MessagesButton(),
        const SizedBox(width: 4),
      ],
    );
  }

  String _titleForIndex(BuildContext context, int index) => switch (index) {
        1 => context.l10n.navWallet,
        2 => context.l10n.navHistory,
        3 => context.l10n.navAlerts,
        4 => context.l10n.navProfileShort,
        _ => context.l10n.navFriends,
      };
}
