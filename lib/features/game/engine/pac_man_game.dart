import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/services/game_settings.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/dependency_injection/injection.dart';
import '../data/level_data.dart';
import '../levels/level_manager.dart';
import '../effects/particle_manager.dart';
import '../entities/ghost_component.dart';
import '../entities/player_component.dart';
import '../levels/maze_component.dart';

enum GamePhase { ready, playing, frightened, dying, gameOver, levelComplete, gameWon }

class PacManGame extends FlameGame with HasKeyboardHandlerComponents {
  PacManGame({
    required this.onScoreAdd,
    required this.onGhostEaten,
    required this.onPhaseChange,
    required this.onLivesChange,
  });

  // ── Callbacks to Flutter UI ───────────────────────────────────────────────
  final void Function(int points) onScoreAdd;
  final void Function(int points) onGhostEaten;
  final void Function(GamePhase phase) onPhaseChange;
  final void Function(int lives) onLivesChange;

  // ── Game components ───────────────────────────────────────────────────────
  late final MazeComponent maze;
  late final PlayerComponent player;
  late final GhostComponent blinky;
  late final GhostComponent pinky;
  late final GhostComponent inky;
  late final GhostComponent clyde;

  List<GhostComponent> get ghosts => [blinky, pinky, inky, clyde];

  // ── Shared game data ──────────────────────────────────────────────────────
  late List<List<int>> mapState;
  final Map<Point<int>, PositionComponent> pellets = {};

  // ── Game phase & lives ────────────────────────────────────────────────────
  GamePhase _phase = GamePhase.ready;
  GamePhase get phase => _phase;
  int _lives = 3;

  late final LevelManager levelManager;
  late final RectangleComponent _fader;

  int _pelletsRemaining = 0;
  int _pelletsEaten = 0;

  // ── Scatter / Chase cycle ─────────────────────────────────────────────────
  // Alternating durations (seconds): scatter 7, chase 20, scatter 7, chase 20,
  //   scatter 5, chase 20, scatter 5, chase ∞
  static const List<double> _cycleDurations = [
    7, 20, 7, 20, 5, 20, 5, double.infinity
  ];
  static const List<bool> _cycleIsChase = [
    false, true, false, true, false, true, false, true
  ];
  int _cycleIdx = 0;
  double _cycleTimer = 0.0;
  bool _isChase = false;
  bool get isChaseMode => _isChase;

  // ── Frightened mode ───────────────────────────────────────────────────────
  double _frightenedTimer = 0.0;
  static const double _frightenedDuration = 10.0;
  static const double _blinkStartAt = 3.0; // Start blinking 3s before end
  bool _blinkSignalled = false;
  int _ghostsEatenCombo = 0;

  // ── Player death ──────────────────────────────────────────────────────────
  double _dyingTimer = 0.0;
  static const double _dyingDuration = 2.0;

  // ── Ready countdown before each life ─────────────────────────────────────
  double _readyTimer = 2.5;

  // ── Ghost house exit scheduling ───────────────────────────────────────────
  bool _pinkyExited = false;
  bool _inkyExited = false;
  bool _clydeExited = false;
  double _ghostExitTimer = 0.0;

  // ── Exposed to ghosts ─────────────────────────────────────────────────────
  double get ghostSpeedMultiplier => GameSettings.ghostSpeedMultiplier;

  // ── Flame overrides ───────────────────────────────────────────────────────
  @override
  Color backgroundColor() => Colors.black;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    levelManager = LevelManager();
    mapState = levelManager.currentMap;

    // Count pellets once
    for (final row in mapState) {
      for (final cell in row) {
        if (cell == 2 || cell == 3) _pelletsRemaining++;
      }
    }

    maze = MazeComponent();
    player = PlayerComponent();
    blinky = GhostComponent(ghostType: GhostType.blinky);
    pinky = GhostComponent(ghostType: GhostType.pinky);
    inky = GhostComponent(ghostType: GhostType.inky);
    clyde = GhostComponent(ghostType: GhostType.clyde);

    world
      ..add(maze)
      ..add(player)
      ..add(blinky)
      ..add(pinky)
      ..add(inky)
      ..add(clyde)
      ..add(_startKeyListener());

    _fader = RectangleComponent(
      size: Vector2(
        LevelData.newLevel1[0].length * LevelData.tileSize.toDouble(),
        LevelData.newLevel1.length * LevelData.tileSize.toDouble(),
      ),
      paint: Paint()..color = Colors.black.withOpacity(0.0),
    );
    _fader.priority = 100;
    world.add(_fader);

    // Camera: show the entire maze
    final mazeW =
        LevelData.newLevel1[0].length * LevelData.tileSize.toDouble();
    final mazeH =
        LevelData.newLevel1.length * LevelData.tileSize.toDouble();
    final mazeSize = Vector2(mazeW, mazeH);
    camera.viewfinder.visibleGameSize = mazeSize;
    camera.viewfinder.position = mazeSize / 2;
    camera.viewfinder.anchor = Anchor.center;
  }

  @override
  void update(double dt) {
    super.update(dt);

    switch (_phase) {
      case GamePhase.ready:
        // Wait for key press handled in onKeyEvent
        break;

      case GamePhase.playing:
        _tickScatterChase(dt);
        _tickGhostExits(dt);
        _checkCollisions();

      case GamePhase.frightened:
        _tickScatterChase(dt);
        _tickFrightened(dt);
        _checkCollisions();

      case GamePhase.dying:
        _dyingTimer -= dt;
        if (_dyingTimer <= 0) {
          _lives--;
          onLivesChange(_lives);
          if (_lives <= 0) {
            _phase = GamePhase.gameOver;
            onPhaseChange(_phase);
          } else {
            _resetAfterDeath();
          }
        }

      case GamePhase.gameOver:
      case GamePhase.levelComplete:
      case GamePhase.gameWon:
        break;
    }
  }

  Component _startKeyListener() {
    return _StartKeyListener();
  }

  void startGameFromReady() {
    if (_phase == GamePhase.ready) {
      _phase = GamePhase.playing;
      player.isActive = true;
      onPhaseChange(_phase);
    }
  }

  void _loadCurrentLevel() {
    mapState = levelManager.currentMap;
    _pelletsRemaining = 0;
    _pelletsEaten = 0;
    for (final row in mapState) {
      for (final cell in row) {
        if (cell == 2 || cell == 3) _pelletsRemaining++;
      }
    }
    
    // Clear and reload maze
    maze.reload();
    
    _resetPositions();
  }

  void _resetPositions() {
    player.resetPlayer();
    for (final g in ghosts) {
      g.resetToSpawn();
    }
    _pinkyExited = false;
    _inkyExited = false;
    _clydeExited = false;
    _ghostExitTimer = 0.0;
    // Reset scatter/chase
    _cycleIdx = 0;
    _cycleTimer = 0;
    _isChase = false;
    
    _phase = GamePhase.ready;
    onPhaseChange(_phase);
  }

  // ── Scatter / Chase cycling ───────────────────────────────────────────────
  void _tickScatterChase(double dt) {
    if (_cycleIdx >= _cycleDurations.length - 1) return;
    _cycleTimer += dt;
    if (_cycleTimer >= _cycleDurations[_cycleIdx]) {
      _cycleTimer = 0;
      _cycleIdx++;
      if (_cycleIdx < _cycleIsChase.length) {
        _isChase = _cycleIsChase[_cycleIdx];
      }
    }
  }

  // ── Ghost house exit scheduling ───────────────────────────────────────────
  void _tickGhostExits(double dt) {
    _ghostExitTimer += dt;
    if (!_pinkyExited && _ghostExitTimer >= 1.5) {
      pinky.requestExit();
      _pinkyExited = true;
    }
    if (!_inkyExited && _ghostExitTimer >= 3.0) {
      inky.requestExit();
      _inkyExited = true;
    }
    if (!_clydeExited && _ghostExitTimer >= 4.5) {
      clyde.requestExit();
      _clydeExited = true;
    }
  }

  // ── Frightened timer ──────────────────────────────────────────────────────
  void _tickFrightened(double dt) {
    _frightenedTimer -= dt;

    if (!_blinkSignalled && _frightenedTimer <= _blinkStartAt) {
      _blinkSignalled = true;
      for (final g in ghosts) {
        g.startBlinking();
      }
    }

    if (_frightenedTimer <= 0) {
      _ghostsEatenCombo = 0;
      _phase = GamePhase.playing;
      for (final g in ghosts) {
        g.exitFrightened();
      }
      onPhaseChange(_phase);
    }
  }

  // ── Player ↔ Ghost collision ───────────────────────────────────────────────
  void _checkCollisions() {
    if (!player.isActive || _phase == GamePhase.dying) return;

    for (final ghost in ghosts) {
      if (ghost.mode == GhostMode.eaten ||
          ghost.mode == GhostMode.inHouse ||
          ghost.mode == GhostMode.exitingHouse) continue;

      final dist = (ghost.position - player.position).length;
      if (dist < LevelData.tileSize * 0.75) {
        if (ghost.mode == GhostMode.frightened) {
          _consumeGhost(ghost);
        } else {
          _killPlayer();
          return;
        }
      }
    }
  }

  void _consumeGhost(GhostComponent ghost) {
    ghost.setEaten();
    _ghostsEatenCombo++;
    final pts = 100; // User requested exactly 100 points
    ParticleManager.spawnScore(world, pts, ghost.position);
    locator<AudioService>().playEatGhost();
    onGhostEaten(pts);
  }

  void _killPlayer() {
    if (_phase == GamePhase.dying) return;
    _phase = GamePhase.dying;
    _dyingTimer = _dyingDuration;
    player.triggerDeath();
    locator<AudioService>().playDeath();
    onPhaseChange(_phase);
  }

  void _resetAfterDeath() {
    _resetPositions();
  }

  // ── Called by PlayerComponent ─────────────────────────────────────────────
  void notifyPelletEaten(int cellType) {
    if (_phase != GamePhase.playing && _phase != GamePhase.frightened) return;

    _pelletsRemaining--;
    _pelletsEaten++;

    if (cellType == 2) {
      locator<AudioService>().playChomp();
      onScoreAdd(10);
    } else if (cellType == 3) {
      locator<AudioService>().playPowerPellet();
      onScoreAdd(50);
      _activateFrightened();
    }

    if (_pelletsRemaining <= 0) {
      if (levelManager.currentLevelIndex >= 7) {
        _phase = GamePhase.gameWon;
        onPhaseChange(_phase);
        ParticleManager.spawnConfetti(world);
      } else {
        _phase = GamePhase.levelComplete;
        onPhaseChange(_phase);
        _fader.add(OpacityEffect.to(1.0, EffectController(duration: 1.0), onComplete: () {
          levelManager.nextLevel();
          _loadCurrentLevel();
          _fader.add(OpacityEffect.to(0.0, EffectController(duration: 1.0)));
        }));
      }
    }
  }

  void _activateFrightened() {
    _frightenedTimer = _frightenedDuration;
    _blinkSignalled = false;
    _ghostsEatenCombo = 0;
    _phase = GamePhase.frightened;
    for (final g in ghosts) {
      g.enterFrightened();
    }
    onPhaseChange(_phase);
  }
}

class _StartKeyListener extends Component with KeyboardHandler, HasGameReference<PacManGame> {
  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent && game.phase == GamePhase.ready) {
      game.startGameFromReady();
    }
    return true; // allow propagation
  }
}
