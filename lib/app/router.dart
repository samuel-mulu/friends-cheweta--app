import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/features/auth/domain/auth_state.dart';
import 'package:friends_game_app/features/communications/messages_screen.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/auth/presentation/screens/login_screen.dart';
import 'package:friends_game_app/features/auth/presentation/screens/password_screen.dart';
import 'package:friends_game_app/features/auth/presentation/screens/register_screen.dart';
import 'package:friends_game_app/features/auth/presentation/screens/splash_screen.dart';
import 'package:friends_game_app/features/game_hub/domain/game_mode.dart';
import 'package:friends_game_app/features/game_hub/presentation/screens/game_hub_screen.dart';
import 'package:friends_game_app/features/dama/presentation/screens/dama_match_screen.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/game_hub/presentation/controllers/game_hub_controller.dart';
import 'package:friends_game_app/features/game_hub/presentation/screens/game_lobby_screen.dart';
import 'package:friends_game_app/features/history/presentation/screens/history_screen.dart';
import 'package:friends_game_app/features/karta/presentation/screens/karta_match_screen.dart';
import 'package:friends_game_app/features/karta/presentation/screens/karta_table_screen.dart';
import 'package:friends_game_app/features/history/presentation/screens/match_detail_screen.dart';
import 'package:friends_game_app/features/history/presentation/screens/match_replay_screen.dart';
import 'package:friends_game_app/features/home/presentation/screens/home_screen.dart';
import 'package:friends_game_app/features/chat/presentation/screens/chats_screen.dart';
import 'package:friends_game_app/features/chat/presentation/screens/direct_chat_screen.dart';
import 'package:friends_game_app/features/ludo/presentation/screens/ludo_match_screen.dart';
import 'package:friends_game_app/features/match/presentation/screens/match_result_screen.dart';
import 'package:friends_game_app/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:friends_game_app/features/payments/presentation/screens/deposit_screen.dart';
import 'package:friends_game_app/features/payments/presentation/screens/payment_history_screen.dart';
import 'package:friends_game_app/features/payments/presentation/screens/withdrawal_screen.dart';
import 'package:friends_game_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:friends_game_app/features/shell/presentation/main_shell.dart';
import 'package:friends_game_app/features/wallet/presentation/screens/wallet_screen.dart';
import 'package:friends_game_app/features/welcome/presentation/controllers/setup_controller.dart';
import 'package:friends_game_app/features/welcome/presentation/screens/welcome_screen.dart';

/// True once the splash intro has played (the app leaves the splash only then,
/// so a fast start never flashes a half-drawn logo).
final splashIntroDoneProvider = StateProvider<bool>((ref) => false);

/// Built once. Auth and splash changes re-run [GoRouter.redirect] through
/// `refreshListenable` instead of rebuilding the router (which reset navigation).
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider.select((auth) => auth.status), (_, __) => refresh.value++);
  ref.listen(splashIntroDoneProvider, (_, __) => refresh.value++);
  ref.listen(setupDoneProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      if (auth.status == AuthStatus.initializing || !ref.read(splashIntroDoneProvider)) {
        return location == '/splash' ? null : '/splash';
      }
      // First open after install: language, look and table before signing in.
      if (!ref.read(setupDoneProvider)) return location == '/welcome' ? null : '/welcome';
      final authRoute = location == '/login' || location == '/register' || location == '/forgot-password';
      if (auth.status == AuthStatus.unauthenticated) return authRoute ? null : '/login';
      if (auth.status == AuthStatus.authenticated && (authRoute || location == '/splash' || location == '/welcome')) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (_, state) => PasswordScreen.reset(initialPhone: state.extra as String?)),
      GoRoute(path: '/change-password', builder: (_, __) => const PasswordScreen.change()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/wallet', builder: (_, __) => const WalletScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/history', builder: (_, __) => const HistoryScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen())]),
        ],
      ),
      GoRoute(
        path: '/deposit',
        builder: (_, state) => DepositScreen(needMinor: int.tryParse(state.uri.queryParameters['need'] ?? '')),
      ),
      GoRoute(path: '/withdraw', builder: (_, __) => const WithdrawalScreen()),
      GoRoute(path: '/deposit-history', builder: (_, __) => const PaymentHistoryScreen(withdrawal: false)),
      GoRoute(path: '/withdrawal-history', builder: (_, __) => const PaymentHistoryScreen(withdrawal: true)),
      GoRoute(path: '/games', builder: (_, __) => const GameHubScreen()),
      GoRoute(path: '/messages', builder: (_, __) => const MessagesScreen()),
      GoRoute(path: '/chats', builder: (_, __) => const ChatsScreen()),
      GoRoute(
        path: '/chats/:userId',
        builder: (_, state) => DirectChatScreen(
          peerId: state.pathParameters['userId'] ?? '',
          peerName: state.extra is String ? state.extra as String : null,
        ),
      ),
      // Each live game: its lobby (rooms + practice) and the live matchmaking room.
      for (final code in liveGameCodes) ...[
        GoRoute(path: GameRoutes.lobby(code), builder: (_, __) => GameLobbyScreen(gameCode: code)),
        GoRoute(
          path: GameRoutes.matchmaking(code),
          // Older links to one stake's room: the game lobby, sitting at that stake.
          builder: (_, state) {
            final mode = state.extra;
            return GameLobbyScreen(gameCode: code, initialStakeId: mode is GameMode ? mode.id : null);
          },
        ),
      ],
      GoRoute(path: '/ludo/match/:matchId', builder: (_, state) => LudoMatchScreen(matchId: state.pathParameters['matchId'] ?? '')),
      GoRoute(path: '/dama/match/:matchId', builder: (_, state) => DamaMatchScreen(matchId: state.pathParameters['matchId'] ?? '')),
      GoRoute(path: '/karta/match/:matchId', builder: (_, state) => KartaMatchScreen(matchId: state.pathParameters['matchId'] ?? '')),
      GoRoute(path: '/karta/table', builder: (_, __) => const KartaTableScreen()),
      for (final code in liveGameCodes)
        GoRoute(
          path: '${GameRoutes.lobby(code)}/result/:matchId',
          builder: (_, state) => MatchResultScreen(gameCode: code, matchId: state.pathParameters['matchId'] ?? ''),
        ),
      GoRoute(path: '/history/:matchId', builder: (_, state) => MatchDetailScreen(matchId: state.pathParameters['matchId'] ?? '')),
      GoRoute(path: '/history/:matchId/replay', builder: (_, state) => MatchReplayScreen(matchId: state.pathParameters['matchId'] ?? '')),
    ],
  );
});
