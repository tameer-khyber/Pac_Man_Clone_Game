import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/direction.dart';
import '../data/level_data.dart';
import '../engine/pac_man_game.dart';
import '../ai/astar_pathfinder.dart';
import '../ai/ghost_strategy.dart';

enum GhostType { blinky, pinky, inky, clyde }

enum GhostMode { inHouse, exitingHouse, normal, frightened, eaten }

/// A ghost entity using tile-centre interpolation for smooth movement.
///
/// Each ghost moves from one tile centre to the next; when it arrives it
/// immediately picks the next direction according to its AI mode.
class GhostComponent extends PositionComponent
    with HasGameReference<PacManGame> {
  GhostComponent({required this.ghostType});

  final GhostType ghostType;

  // ── State ──────────────────────────────────────────────────────────────────
  GhostMode _mode = GhostMode.inHouse;
  GhostMode get mode => _mode;
  
  late GhostStrategy strategy;

  late Point<int> _currentTile;
  late Point<int> _nextTile;
  Direction _direction = Direction.up;
  double _progress = 0.0; // 0..1 interpolation between current ↔ next tile

  // Frightened blinking
  bool _blinking = false;
  double _blinkPhase = 0.0;

  // Exit delay after being eaten and returning to house
  bool _waitingToExit = false;
  double _exitDelay = 0.0;
  static const double _exitDelayDuration = 3.0;

  final Random _rng = Random();

  // ── Speed constants (pixels / second) ─────────────────────────────────────
  static const double _normalSpeed = 70.0;
  static const double _frightenedSpeed = 45.0;
  static const double _eatenSpeed = 160.0;
  static const double _houseSpeed = 30.0;

  // ── Fixed tile positions ───────────────────────────────────────────────────
  static const int _exitCol = 13; // tile column just above ghost house gate
  static const int _exitRow = 11;
  static const int _houseCCol = 13; // ghost house centre col
  static const int _houseCRow = 14; // ghost house centre row

  // ── Scatter corners (one per ghost) ───────────────────────────────────────
  Point<int> get _scatterCorner {
    switch (ghostType) {
      case GhostType.blinky:
        return const Point(25, 0);
      case GhostType.pinky:
        return const Point(2, 0);
      case GhostType.inky:
        return const Point(27, 30);
      case GhostType.clyde:
        return const Point(0, 30);
    }
  }

  Color get _ghostColor {
    switch (ghostType) {
      case GhostType.blinky:
        return Colors.red;
      case GhostType.pinky:
        return const Color(0xFFFFB8FF);
      case GhostType.inky:
        return Colors.cyan;
      case GhostType.clyde:
        return const Color(0xFFFFB852);
    }
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  Future<void> onLoad() async {
    super.onLoad();
    size = Vector2.all(LevelData.tileSize.toDouble());
    anchor = Anchor.center;
    _initSpawn();
  }

  void _initSpawn() {
    switch (ghostType) {
      case GhostType.blinky:
        strategy = BlinkyStrategy();
        _currentTile = const Point(_exitCol, _exitRow);
        _mode = GhostMode.normal;
        _direction = Direction.left;
        break;
      case GhostType.pinky:
        strategy = PinkyStrategy();
        _currentTile = const Point(_houseCCol, _houseCRow);
        _mode = GhostMode.inHouse;
        _direction = Direction.up;
        break;
      case GhostType.inky:
        strategy = InkyStrategy();
        _currentTile = const Point(_houseCCol - 1, _houseCRow);
        _mode = GhostMode.inHouse;
        _direction = Direction.down;
        break;
      case GhostType.clyde:
        strategy = ClydeStrategy();
        _currentTile = const Point(_houseCCol + 1, _houseCRow);
        _mode = GhostMode.inHouse;
        _direction = Direction.up;
        break;
    }
    _nextTile = _safeNextTile(_currentTile, _direction);
    _syncPosition();
  }

  // ── Public API called by PacManGame ───────────────────────────────────────
  void requestExit() {
    if (_mode == GhostMode.inHouse) {
      _mode = GhostMode.exitingHouse;
    }
  }

  void enterFrightened() {
    if (_mode == GhostMode.eaten) return;
    if (_mode != GhostMode.frightened &&
        _mode != GhostMode.inHouse &&
        _mode != GhostMode.exitingHouse) {
      // Reverse current movement direction
      final temp = _nextTile;
      _nextTile = _currentTile;
      _currentTile = temp;
      _progress = 1.0 - _progress;
      _direction = _reverseDir(_direction);
      _mode = GhostMode.frightened;
    }
    _blinking = false;
    _blinkPhase = 0.0;
  }

  void startBlinking() {
    if (_mode != GhostMode.eaten) _blinking = true;
  }

  void exitFrightened() {
    if (_mode == GhostMode.frightened) {
      _mode = GhostMode.normal;
    }
    _blinking = false;
    _blinkPhase = 0.0;
  }

  void setEaten() {
    _mode = GhostMode.eaten;
    _blinking = false;
    _blinkPhase = 0.0;
  }

  void resetToSpawn() {
    _blinking = false;
    _blinkPhase = 0.0;
    _waitingToExit = false;
    _exitDelay = 0.0;
    _progress = 0.0;
    _initSpawn();
  }

  Point<int> get currentTile => _currentTile;

  // ── Update ─────────────────────────────────────────────────────────────────
  @override
  void update(double dt) {
    super.update(dt);

    if (_blinking) _blinkPhase += dt;

    // Post-eaten house wait
    if (_waitingToExit) {
      _exitDelay -= dt;
      if (_exitDelay <= 0) {
        _waitingToExit = false;
        _mode = GhostMode.exitingHouse;
        _direction = Direction.up;
        _nextTile = _safeNextTile(_currentTile, _direction);
      }
      return;
    }

    final double speed;
    switch (_mode) {
      case GhostMode.frightened:
        speed = _frightenedSpeed;
        break;
      case GhostMode.eaten:
        speed = _eatenSpeed;
        break;
      case GhostMode.inHouse:
      case GhostMode.exitingHouse:
        speed = _houseSpeed;
        break;
      default:
        speed = _normalSpeed * game.ghostSpeedMultiplier;
    }

    _progress += (speed * dt) / LevelData.tileSize;

    while (_progress >= 1.0) {
      _progress -= 1.0;
      _currentTile = _nextTile;
      
      final mapWidth = game.mapState.isNotEmpty ? game.mapState.first.length : 28;
      final mapHeight = game.mapState.isNotEmpty ? game.mapState.length : 31;
      
      if (_currentTile.x < 0) {
        _currentTile = Point(mapWidth, _currentTile.y);
      } else if (_currentTile.x >= mapWidth) {
        _currentTile = Point(-1, _currentTile.y);
      }
      
      if (_currentTile.y < 0) {
        _currentTile = Point(_currentTile.x, mapHeight);
      } else if (_currentTile.y >= mapHeight) {
        _currentTile = Point(_currentTile.x, -1);
      }
      
      _pickNextMove();
    }

    _syncPosition();
  }

  // ── Direction decision ─────────────────────────────────────────────────────
  void _pickNextMove() {
    switch (_mode) {
      case GhostMode.inHouse:
        _doInHouseMove();
        break;
      case GhostMode.exitingHouse:
        _doExitMove();
        break;
      case GhostMode.normal:
        _doNormalMove();
        break;
      case GhostMode.frightened:
        _doFrightenedMove();
        break;
      case GhostMode.eaten:
        _doEatenMove();
        break;
    }
  }

  void _doInHouseMove() {
    // Bounce between row 13 and 15 (ghost house interior rows)
    if (_currentTile.y <= 13) {
      _direction = Direction.down;
    } else if (_currentTile.y >= 15) {
      _direction = Direction.up;
    }
    _nextTile = _tileIn(_currentTile, _direction);
  }

  void _doExitMove() {
    // 1. Align column to _exitCol
    if (_currentTile.x < _exitCol) {
      _direction = Direction.right;
      _nextTile = _tileIn(_currentTile, Direction.right);
    } else if (_currentTile.x > _exitCol) {
      _direction = Direction.left;
      _nextTile = _tileIn(_currentTile, Direction.left);
    } else if (_currentTile.y > _exitRow) {
      // 2. Move up until exit row
      _direction = Direction.up;
      _nextTile = _tileIn(_currentTile, Direction.up);
    } else {
      // 3. Exited — start normal movement heading left
      _mode = game.phase == GamePhase.frightened ? GhostMode.frightened : GhostMode.normal;
      _direction = Direction.left;
      _nextTile = _safeNextTile(_currentTile, _direction);
    }
  }

  void _doNormalMove() {
    final target = game.isChaseMode ? strategy.getChaseTarget(game, _currentTile) : _scatterCorner;
    _moveToAStar(target, isEaten: false);
  }

  void _doFrightenedMove() {
    final opposite = _reverseDir(_direction);
    final available = _openDirections(_currentTile, isEaten: false)
        .where((d) => d != opposite)
        .toList();
    _direction = available.isEmpty
        ? opposite
        : available[_rng.nextInt(available.length)];
    _nextTile = _tileIn(_currentTile, _direction);
  }

  void _doEatenMove() {
    const target = Point<int>(_houseCCol, _houseCRow);
    if (_currentTile.x == target.x && _currentTile.y == target.y) {
      // Arrived at house centre — wait, then exit again
      _waitingToExit = true;
      _exitDelay = _exitDelayDuration;
      _mode = GhostMode.inHouse;
      _direction = Direction.up;
      _nextTile = _tileIn(_currentTile, _direction);
      return;
    }
    _moveToAStar(target, isEaten: true);
  }

  void _moveToAStar(Point<int> target, {required bool isEaten}) {
    final path = AStarPathfinder.findPath(game.mapState, _currentTile, target, isEaten);
    
    if (path.isNotEmpty) {
      final next = path.first;
      
      final mapWidth = game.mapState.isNotEmpty ? game.mapState.first.length : 28;
      final mapHeight = game.mapState.isNotEmpty ? game.mapState.length : 31;
      
      // Handle tunnel wrap calculation
      if (_currentTile.x == mapWidth - 1 && next.x == 0) {
        _direction = Direction.right;
        _nextTile = Point(mapWidth, _currentTile.y);
      } else if (_currentTile.x == 0 && next.x == mapWidth - 1) {
        _direction = Direction.left;
        _nextTile = Point(-1, _currentTile.y);
      } else if (_currentTile.y == mapHeight - 1 && next.y == 0) {
        _direction = Direction.down;
        _nextTile = Point(_currentTile.x, mapHeight);
      } else if (_currentTile.y == 0 && next.y == mapHeight - 1) {
        _direction = Direction.up;
        _nextTile = Point(_currentTile.x, -1);
      } else {
        if (next.x > _currentTile.x) _direction = Direction.right;
        else if (next.x < _currentTile.x) _direction = Direction.left;
        else if (next.y > _currentTile.y) _direction = Direction.down;
        else if (next.y < _currentTile.y) _direction = Direction.up;
        _nextTile = next;
      }
    } else {
      // Fallback
      _moveToward(target, allowReversal: false, isEaten: isEaten);
    }
  }

  // ── Pathfinding helpers ────────────────────────────────────────────────────
  void _moveToward(
    Point<int> target, {
    required bool allowReversal,
    required bool isEaten,
  }) {
    final opposite = _reverseDir(_direction);
    var candidates = _openDirections(_currentTile, isEaten: isEaten)
        .where((d) => allowReversal ? true : d != opposite)
        .toList();

    if (candidates.isEmpty) {
      candidates = _openDirections(_currentTile, isEaten: isEaten);
    }
    if (candidates.isEmpty) {
      // Completely stuck — stay put
      _nextTile = _currentTile;
      return;
    }

    // Classic Pac-Man: prefer Up > Left > Down > Right when equidistant
    const dirOrder = [
      Direction.up,
      Direction.left,
      Direction.down,
      Direction.right
    ];
    candidates.sort((a, b) {
      final da = _dist(_tileIn(_currentTile, a), target);
      final db = _dist(_tileIn(_currentTile, b), target);
      if ((da - db).abs() < 0.001) {
        return dirOrder.indexOf(a).compareTo(dirOrder.indexOf(b));
      }
      return da.compareTo(db);
    });

    _direction = candidates.first;
    _nextTile = _tileIn(_currentTile, _direction);
  }

  List<Direction> _openDirections(Point<int> tile, {required bool isEaten}) {
    return [Direction.up, Direction.down, Direction.left, Direction.right]
        .where((d) => !_isGhostWall(_tileIn(tile, d), isEaten: isEaten))
        .toList();
  }

  bool _isGhostWall(Point<int> tile, {required bool isEaten}) {
    final map = game.mapState;
    if (map.isEmpty) return true;
    
    // Wrap y for tunnel check
    int checkY = tile.y;
    if (checkY < 0) checkY = 0;
    else if (checkY >= map.length) checkY = map.length - 1;

    final row = map[checkY];
    
    // Wrap x for tunnel check
    int checkX = tile.x;
    if (checkX < 0) checkX = 0;
    else if (checkX >= row.length) checkX = row.length - 1;
    
    final cell = row[checkX];
    if (cell == 1) return true; // solid wall
    // Gate (4): only passable when eaten or exiting house
    if (cell == 4) {
      return !isEaten &&
          _mode != GhostMode.exitingHouse &&
          _mode != GhostMode.inHouse;
    }
    // Ghost house interior (5): only in house-related modes
    if (cell == 5) {
      return !isEaten &&
          _mode != GhostMode.inHouse &&
          _mode != GhostMode.exitingHouse;
    }
    return false;
  }

  // ── Utility ────────────────────────────────────────────────────────────────
  Point<int> _tileIn(Point<int> tile, Direction dir) {
    switch (dir) {
      case Direction.up:
        return Point(tile.x, tile.y - 1);
      case Direction.down:
        return Point(tile.x, tile.y + 1);
      case Direction.left:
        return Point(tile.x - 1, tile.y);
      case Direction.right:
        return Point(tile.x + 1, tile.y);
      case Direction.none:
        return tile;
    }
  }

  Point<int> _ahead(Point<int> tile, Direction dir, int n) {
    switch (dir) {
      case Direction.up:
        return Point(tile.x, tile.y - n);
      case Direction.down:
        return Point(tile.x, tile.y + n);
      case Direction.left:
        return Point(tile.x - n, tile.y);
      case Direction.right:
        return Point(tile.x + n, tile.y);
      case Direction.none:
        return tile;
    }
  }

  Direction _reverseDir(Direction dir) {
    switch (dir) {
      case Direction.up:
        return Direction.down;
      case Direction.down:
        return Direction.up;
      case Direction.left:
        return Direction.right;
      case Direction.right:
        return Direction.left;
      case Direction.none:
        return Direction.none;
    }
  }

  double _dist(Point<int> a, Point<int> b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    return sqrt((dx * dx + dy * dy).toDouble());
  }

  Point<int> _safeNextTile(Point<int> from, Direction preferred) {
    final next = _tileIn(from, preferred);
    if (!_isGhostWall(next,
        isEaten: _mode == GhostMode.eaten ||
            _mode == GhostMode.inHouse ||
            _mode == GhostMode.exitingHouse)) {
      return next;
    }
    // Try other directions
    for (final d in [
      Direction.left,
      Direction.right,
      Direction.up,
      Direction.down,
    ]) {
      final t = _tileIn(from, d);
      if (!_isGhostWall(t,
          isEaten: _mode == GhostMode.eaten ||
              _mode == GhostMode.inHouse ||
              _mode == GhostMode.exitingHouse)) {
        _direction = d;
        return t;
      }
    }
    return next; // fallback
  }

  void _syncPosition() {
    final sx = (_currentTile.x + 0.5) * LevelData.tileSize;
    final sy = (_currentTile.y + 0.5) * LevelData.tileSize;
    final ex = (_nextTile.x + 0.5) * LevelData.tileSize;
    final ey = (_nextTile.y + 0.5) * LevelData.tileSize;
    position.x = sx + (ex - sx) * _progress;
    position.y = sy + (ey - sy) * _progress;
  }

  // ── Rendering ──────────────────────────────────────────────────────────────
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final isEaten = _mode == GhostMode.eaten;
    final isFrightened = game.phase == GamePhase.frightened && !isEaten;

    if (!isEaten) {
      final Color bodyColor;
      if (isFrightened) {
        if (_blinking) {
          bodyColor = (_blinkPhase * 6).floor() % 2 == 0
              ? const Color(0xFF2121DE)
              : Colors.white;
        } else {
          bodyColor = const Color(0xFF2121DE);
        }
      } else {
        bodyColor = _ghostColor;
      }
      _renderBody(canvas, bodyColor);
      if (isFrightened) _renderFrightenedFace(canvas, bodyColor);
    }

    _renderEyes(canvas, isFrightened: isFrightened, isEaten: isEaten);
  }

  void _renderBody(Canvas canvas, Color color) {
    final paint = Paint()..color = color;
    final double w = size.x;
    final double h = size.y;

    final path = Path();
    // Left edge up to where the dome starts
    path.moveTo(0, w * 0.5);
    // Top dome (semicircle, left → right)
    path.arcToPoint(
      Offset(w, w * 0.5),
      radius: Radius.circular(w * 0.5),
      clockwise: true,
    );
    // Right edge down
    path.lineTo(w, h - 2);

    // Wavy bottom skirt (right → left) using a sine envelope
    const int steps = 24;
    const int bumps = 3;
    for (int i = steps - 1; i >= 0; i--) {
      final double t = i / steps;
      final double x = t * w;
      final double dy = sin(t * bumps * pi).abs() * 3.5;
      path.lineTo(x, h - 2 + dy);
    }

    // Left edge back up
    path.lineTo(0, w * 0.5);
    path.close();

    canvas.drawPath(path, paint);
  }

  void _renderFrightenedFace(Canvas canvas, Color bodyColor) {
    final double w = size.x;
    final double h = size.y;
    // Contrast colour
    final faceColor =
        bodyColor == Colors.white ? const Color(0xFF2121DE) : Colors.white;
    final linePaint = Paint()
      ..color = faceColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Zigzag mouth
    final path = Path()
      ..moveTo(w * 0.25, h * 0.68)
      ..lineTo(w * 0.35, h * 0.58)
      ..lineTo(w * 0.45, h * 0.68)
      ..lineTo(w * 0.55, h * 0.58)
      ..lineTo(w * 0.65, h * 0.68)
      ..lineTo(w * 0.75, h * 0.58);
    canvas.drawPath(path, linePaint);
  }

  void _renderEyes(
      Canvas canvas, {required bool isFrightened, required bool isEaten}) {
    final double w = size.x;
    final double h = size.y;

    if (isFrightened) {
      // Frightened: small white dots (invert if blinking white)
      final bool whiteBody =
          _blinking && (_blinkPhase * 6).floor() % 2 != 0;
      final dotColor = whiteBody ? const Color(0xFF2121DE) : Colors.white;
      final p = Paint()..color = dotColor;
      canvas.drawCircle(Offset(w * 0.32, h * 0.45), 1.8, p);
      canvas.drawCircle(Offset(w * 0.68, h * 0.45), 1.8, p);
      return;
    }

    // Normal / eaten: sclera + directional pupil
    final scleraPaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = const Color(0xFF2121DE);

    // Sclera ovals
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.3, h * 0.38),
          width: w * 0.28,
          height: h * 0.30),
      scleraPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.7, h * 0.38),
          width: w * 0.28,
          height: h * 0.30),
      scleraPaint,
    );

    // Pupil offset based on direction of travel
    double px = 0, py = 0;
    switch (_direction) {
      case Direction.left:
        px = -w * 0.05;
        break;
      case Direction.right:
        px = w * 0.05;
        break;
      case Direction.up:
        py = -h * 0.05;
        break;
      case Direction.down:
        py = h * 0.05;
        break;
      case Direction.none:
        break;
    }

    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.3 + px, h * 0.38 + py),
          width: w * 0.14,
          height: h * 0.16),
      pupilPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.7 + px, h * 0.38 + py),
          width: w * 0.14,
          height: h * 0.16),
      pupilPaint,
    );
  }
}
