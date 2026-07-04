import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/direction.dart';
import '../data/level_data.dart';
import '../engine/pac_man_game.dart';

class PlayerComponent extends PositionComponent
    with KeyboardHandler, HasGameReference<PacManGame> {
  PlayerComponent() {
    size = Vector2.all(LevelData.tileSize.toDouble());
    anchor = Anchor.center;
  }

  static const double baseSpeed = 80.0; // pixels per second
  
  bool isActive = false;
  bool _isDying = false;

  Direction currentDirection = Direction.none;
  Direction nextDirection = Direction.none;

  late final Paint _paint;
  
  // Animation state
  double _mouthTimer = 0.0;
  bool _mouthClosing = true;
  double _mouthAngle = pi / 4;
  
  // Death animation state
  double _deathTimer = 0.0;

  @override
  Future<void> onLoad() async {
    super.onLoad();
    _paint = Paint()..color = Colors.yellow;
    resetPlayer();
  }
  
  void resetPlayer() {
    isActive = false;
    _isDying = false;
    currentDirection = Direction.none;
    nextDirection = Direction.none;
    _mouthTimer = 0.0;
    _mouthAngle = pi / 4;
    _deathTimer = 0.0;
    
    // Spawn point: Row 17, Col 13.5 (center of the level below ghost house)
    position = Vector2(
      13.5 * LevelData.tileSize + LevelData.tileSize / 2,
      17 * LevelData.tileSize + LevelData.tileSize / 2,
    );
  }

  void triggerDeath() {
    isActive = false;
    _isDying = true;
    _deathTimer = 0.0;
  }

  Point<int> get currentTile {
    return Point(
      (position.x / LevelData.tileSize).floor(),
      (position.y / LevelData.tileSize).floor(),
    );
  }

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (!isActive) return super.onKeyEvent(event, keysPressed);

    if (event is KeyDownEvent) {
      final key = event.logicalKey;
      if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyW ||
          keysPressed.contains(LogicalKeyboardKey.arrowUp) ||
          keysPressed.contains(LogicalKeyboardKey.keyW)) {
        nextDirection = Direction.up;
      } else if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS ||
          keysPressed.contains(LogicalKeyboardKey.arrowDown) ||
          keysPressed.contains(LogicalKeyboardKey.keyS)) {
        nextDirection = Direction.down;
      } else if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA ||
          keysPressed.contains(LogicalKeyboardKey.arrowLeft) ||
          keysPressed.contains(LogicalKeyboardKey.keyA)) {
        nextDirection = Direction.left;
      } else if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.keyD ||
          keysPressed.contains(LogicalKeyboardKey.arrowRight) ||
          keysPressed.contains(LogicalKeyboardKey.keyD)) {
        nextDirection = Direction.right;
      }
    }
    return super.onKeyEvent(event, keysPressed);
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    if (_isDying) {
      _deathTimer += dt;
      return;
    }

    if (!isActive) return;

    // Chomp animation
    _mouthTimer += dt;
    if (_mouthTimer > 0.05) {
      _mouthTimer = 0;
      if (_mouthClosing) {
        _mouthAngle -= 0.15;
        if (_mouthAngle <= 0) {
          _mouthAngle = 0;
          _mouthClosing = false;
        }
      } else {
        _mouthAngle += 0.15;
        if (_mouthAngle >= pi / 4) {
          _mouthAngle = pi / 4;
          _mouthClosing = true;
        }
      }
    }

    // If we have a buffered nextDirection, try to apply it
    if (nextDirection != Direction.none && nextDirection != currentDirection) {
      if (_canMoveInDirection(nextDirection)) {
        // Snap to center of current tile path if we are changing axis
        if (currentDirection.isHorizontal && nextDirection.isVertical) {
          position.x = _getSnappedX();
        } else if (currentDirection.isVertical && nextDirection.isHorizontal) {
          position.y = _getSnappedY();
        }
        currentDirection = nextDirection;
        nextDirection = Direction.none;
      }
    }

    // Attempt to move in current direction
    if (currentDirection != Direction.none) {
      if (_canMoveInDirection(currentDirection)) {
        final double ds = baseSpeed * dt;
        switch (currentDirection) {
          case Direction.up:
            position.y -= ds;
            break;
          case Direction.down:
            position.y += ds;
            break;
          case Direction.left:
            position.x -= ds;
            break;
          case Direction.right:
            position.x += ds;
            break;
          case Direction.none:
            break;
        }

        // Tunnel teleportation logic
        final mapWidth = game.mapState.isNotEmpty ? game.mapState.first.length : 28;
        final mapHeight = game.mapState.isNotEmpty ? game.mapState.length : 31;
        
        if (position.x < -LevelData.tileSize) {
          position.x = mapWidth * LevelData.tileSize.toDouble();
        } else if (position.x > mapWidth * LevelData.tileSize) {
          position.x = -LevelData.tileSize.toDouble();
        }

        if (position.y < -LevelData.tileSize) {
          position.y = mapHeight * LevelData.tileSize.toDouble();
        } else if (position.y > mapHeight * LevelData.tileSize) {
          position.y = -LevelData.tileSize.toDouble();
        }
        
        _checkPelletCollision();
      } else {
        // Snap to center when blocked to prevent getting misaligned and stuck
        if (currentDirection.isHorizontal) {
          position.x = _getSnappedX();
        } else if (currentDirection.isVertical) {
          position.y = _getSnappedY();
        }
      }
    }
  }

  void _checkPelletCollision() {
    final int tileX = (position.x / LevelData.tileSize).floor();
    final int tileY = (position.y / LevelData.tileSize).floor();

    if (tileY >= 0 && tileY < game.mapState.length) {
      if (tileX >= 0 && tileX < game.mapState[tileY].length) {
        final int cell = game.mapState[tileY][tileX];
        if (cell == 2 || cell == 3) {
          game.mapState[tileY][tileX] = 0;
          final point = Point(tileX, tileY);
          final pellet = game.pellets[point];
          if (pellet != null) {
            pellet.removeFromParent();
            game.pellets.remove(point);
            
            // Notify game engine
            game.notifyPelletEaten(cell);
          }
        }
      }
    }
  }

  bool _canMoveInDirection(Direction dir) {
    if (dir == Direction.none) return false;
    if (currentDirection.isOpposite(dir)) return true;

    const double lookAhead = LevelData.tileSize / 2;
    double checkX = position.x;
    double checkY = position.y;

    switch (dir) {
      case Direction.up:
        checkY -= lookAhead;
        if ((position.x - _getSnappedX()).abs() > 2.0) return false;
        break;
      case Direction.down:
        checkY += lookAhead;
        if ((position.x - _getSnappedX()).abs() > 2.0) return false;
        break;
      case Direction.left:
        checkX -= lookAhead;
        if ((position.y - _getSnappedY()).abs() > 2.0) return false;
        break;
      case Direction.right:
        checkX += lookAhead;
        if ((position.y - _getSnappedY()).abs() > 2.0) return false;
        break;
      case Direction.none:
        return false;
    }

    final int tileX = (checkX / LevelData.tileSize).floor();
    final int tileY = (checkY / LevelData.tileSize).floor();

    return !_isWall(tileX, tileY);
  }

  bool _isWall(int tileX, int tileY) {
    if (tileY < 0) {
      if (game.mapState.isEmpty) return true;
      final bottomRow = game.mapState.last;
      if (tileX >= 0 && tileX < bottomRow.length) {
        return bottomRow[tileX] == 1 || bottomRow[tileX] == 4;
      }
      return true;
    }
    if (tileY >= game.mapState.length) {
      if (game.mapState.isEmpty) return true;
      final topRow = game.mapState.first;
      if (tileX >= 0 && tileX < topRow.length) {
        return topRow[tileX] == 1 || topRow[tileX] == 4;
      }
      return true;
    }
    
    final row = game.mapState[tileY];
    if (tileX < 0) {
      return row.first == 1 || row.first == 4;
    }
    if (tileX >= row.length) {
      return row.last == 1 || row.last == 4;
    }
    
    final int cell = row[tileX];
    return cell == 1 || cell == 4; // Wall or Gate
  }

  double _getSnappedX() => ((position.x / LevelData.tileSize).floor() * LevelData.tileSize) + (LevelData.tileSize / 2);
  double _getSnappedY() => ((position.y / LevelData.tileSize).floor() * LevelData.tileSize) + (LevelData.tileSize / 2);

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final centerOffset = Offset(size.x / 2, size.y / 2);
    
    if (_isDying) {
      // Death animation: Pac-Man folds in on himself
      final double progress = (_deathTimer / 1.5).clamp(0.0, 1.0); // 1.5s animation
      if (progress >= 1.0) return; // completely gone
      
      final double deathAngle = pi * progress;
      canvas.drawArc(
        Rect.fromCenter(center: centerOffset, width: size.x, height: size.y),
        deathAngle + 3 * pi / 2, // point up and fold
        2 * pi - 2 * deathAngle,
        true,
        _paint,
      );
      return;
    }

    double startAngle = 0;
    double sweepAngle = 2 * pi;

    if (currentDirection != Direction.none || isActive) {
      sweepAngle = 2 * pi - _mouthAngle;

      switch (currentDirection) {
        case Direction.right:
          startAngle = _mouthAngle / 2;
          break;
        case Direction.down:
          startAngle = _mouthAngle / 2 + pi / 2;
          break;
        case Direction.left:
          startAngle = _mouthAngle / 2 + pi;
          break;
        case Direction.up:
          startAngle = _mouthAngle / 2 + 3 * pi / 2;
          break;
        case Direction.none:
          startAngle = _mouthAngle / 2; // Default facing right
          break;
      }
    }

    canvas.drawArc(
      Rect.fromCenter(center: centerOffset, width: size.x, height: size.y),
      startAngle,
      sweepAngle,
      true,
      _paint,
    );
  }
}
