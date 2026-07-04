import 'package:go_router/go_router.dart';
import '../../features/game/presentation/game_screen.dart';
import '../../features/menu/presentation/menu_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/leaderboard/presentation/leaderboard_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const MenuScreen(),
    ),
    GoRoute(
      path: '/game',
      builder: (context, state) => const GameScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/leaderboard',
      builder: (context, state) => const LeaderboardScreen(),
    ),
  ],
);
