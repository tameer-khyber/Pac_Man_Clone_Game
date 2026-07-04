import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../engine/pac_man_game.dart';

class GameState {
  const GameState({
    this.score = 0,
    this.lives = 3,
    this.phase = GamePhase.ready,
  });

  final int score;
  final int lives;
  final GamePhase phase;

  GameState copyWith({int? score, int? lives, GamePhase? phase}) {
    return GameState(
      score: score ?? this.score,
      lives: lives ?? this.lives,
      phase: phase ?? this.phase,
    );
  }
}

class GameStateNotifier extends Notifier<GameState> {
  @override
  GameState build() => const GameState();

  void addScore(int points) {
    state = state.copyWith(score: state.score + points);
  }

  void setLives(int lives) {
    state = state.copyWith(lives: lives);
  }

  void setPhase(GamePhase phase) {
    state = state.copyWith(phase: phase);
  }

  void reset() {
    state = const GameState();
  }
}

final gameStateProvider = NotifierProvider<GameStateNotifier, GameState>(() {
  return GameStateNotifier();
});
