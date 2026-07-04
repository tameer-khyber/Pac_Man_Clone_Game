import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/high_score_service.dart';
import '../engine/pac_man_game.dart';
import 'providers/game_state_provider.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late final PacManGame game;
  int highScore = 0;

  @override
  void initState() {
    super.initState();
    highScore = HighScoreService.getHighScore();
    
    // Reset state here instead of dispose to avoid unmounted errors
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameStateProvider.notifier).reset();
    });
    
    // Defer game creation so we can access ref in callbacks
    game = PacManGame(
      onScoreAdd: (points) {
        Future.microtask(() => ref.read(gameStateProvider.notifier).addScore(points));
      },
      onGhostEaten: (points) {
        Future.microtask(() => ref.read(gameStateProvider.notifier).addScore(points));
        // We could also trigger a floating text effect here if desired
      },
      onPhaseChange: (phase) {
        Future.microtask(() {
          ref.read(gameStateProvider.notifier).setPhase(phase);
          if (phase == GamePhase.gameOver) {
            final score = ref.read(gameStateProvider).score;
            HighScoreService.addScore(score);
          }
        });
      },
      onLivesChange: (lives) {
        Future.microtask(() => ref.read(gameStateProvider.notifier).setLives(lives));
      },
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameStateProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Flame Game ──────────────────────────────────────────────────────
          Positioned.fill(
            child: SafeArea(
              child: GameWidget(
                game: game,
                // Focus Node is implicitly handled by GameWidget for keyboard
              ),
            ),
          ),
          
          // ── HUD Overlay ─────────────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Score
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SCORE', style: TextStyle(color: Colors.white70, fontSize: 16, fontFamily: 'Courier')),
                    Text('${gameState.score}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Courier')),
                  ],
                ),
                // High Score
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('HIGH SCORE', style: TextStyle(color: Colors.white70, fontSize: 16, fontFamily: 'Courier')),
                    Text('${highScore > gameState.score ? highScore : gameState.score}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Courier')),
                  ],
                ),
              ],
            ),
          ),

          // ── Footer Overlay (Lives) ──────────────────────────────────────────
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 10,
            left: 20,
            child: Row(
              children: List.generate(
                gameState.lives,
                (index) => const Padding(
                  padding: EdgeInsets.only(right: 8.0),
                  child: Icon(Icons.pie_chart, color: Colors.yellow, size: 28),
                ),
              ),
            ),
          ),

          // ── Phase Messages ──────────────────────────────────────────────────
          if (gameState.phase == GamePhase.ready)
            const Center(
              child: Text(
                'READY!',
                style: TextStyle(color: Colors.yellow, fontSize: 40, fontWeight: FontWeight.bold, fontFamily: 'Courier'),
              ),
            ),
            
          if (gameState.phase == GamePhase.gameOver)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'GAME OVER',
                    style: TextStyle(color: Colors.red, fontSize: 48, fontWeight: FontWeight.bold, fontFamily: 'Courier'),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () {
                      context.go('/');
                    },
                    child: const Text('MAIN MENU', style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),

          if (gameState.phase == GamePhase.levelComplete)
            const Center(
              child: Text(
                'LEVEL CLEAR!',
                style: TextStyle(color: Colors.green, fontSize: 48, fontWeight: FontWeight.bold, fontFamily: 'Courier'),
              ),
            ),
            
          if (gameState.phase == GamePhase.gameWon)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'YOU WIN!',
                    style: TextStyle(color: Colors.orangeAccent, fontSize: 64, fontWeight: FontWeight.bold, fontFamily: 'Courier'),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () {
                      context.go('/');
                    },
                    child: const Text('BACK TO MENU', style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),

          // Back button
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 10,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.exit_to_app, color: Colors.white54, size: 32),
              onPressed: () => context.go('/'),
            ),
          ),
        ],
      ),
    );
  }
}
