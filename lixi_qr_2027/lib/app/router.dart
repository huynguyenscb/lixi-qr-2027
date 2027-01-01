import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:lixi_qr_2027/features/about/presentation/about_screen.dart';
import 'package:lixi_qr_2027/features/canvas_editor/presentation/canvas_editor_screen.dart';
import 'package:lixi_qr_2027/features/export_wallpaper/presentation/export_wallpaper_screen.dart';
import 'package:lixi_qr_2027/features/home/presentation/home_screen.dart';
import 'package:lixi_qr_2027/features/kiosk/presentation/kiosk_screen.dart';
import 'package:lixi_qr_2027/features/ledger/presentation/ledger_screen.dart';
import 'package:lixi_qr_2027/features/lucky_draw/presentation/lucky_draw_screen.dart';
import 'package:lixi_qr_2027/features/mini_games/presentation/baucua_game_screen.dart';
import 'package:lixi_qr_2027/features/mini_games/presentation/loto_game_screen.dart';
import 'package:lixi_qr_2027/features/mini_games/presentation/mini_games_hub_screen.dart';
import 'package:lixi_qr_2027/features/qr_setup/presentation/qr_setup_screen.dart';
import 'package:lixi_qr_2027/features/wishes/presentation/wishes_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const HomeScreen(),
    ),
    GoRoute(
      path: '/qr-setup',
      builder: (_, state) => QrSetupScreen(
        fromEditor: state.uri.queryParameters['fromEditor'] == 'true',
      ),
    ),
    GoRoute(
      path: '/editor',
      builder: (_, __) => const CanvasEditorScreen(),
    ),
    GoRoute(
      path: '/export',
      builder: (_, state) => ExportWallpaperScreen(
        imageBytes: state.extra as Uint8List,
      ),
    ),
    GoRoute(
      path: '/wishes',
      builder: (_, __) => const WishesScreen(),
    ),
    GoRoute(
      path: '/lucky-draw',
      builder: (_, __) => const LuckyDrawScreen(),
    ),
    GoRoute(
      path: '/kiosk',
      builder: (_, __) => const KioskScreen(),
    ),
    GoRoute(
      path: '/ledger',
      builder: (_, __) => const LedgerScreen(),
    ),
    GoRoute(
      path: '/about',
      builder: (_, __) => const AboutScreen(),
    ),
    GoRoute(
      path: '/games',
      builder: (_, __) => const MiniGamesHubScreen(),
    ),
    GoRoute(
      path: '/games/loto',
      builder: (_, __) => const LotoGameScreen(),
    ),
    GoRoute(
      path: '/games/baucua',
      builder: (_, __) => const BauCuaGameScreen(),
    ),
  ],
);
