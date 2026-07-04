import 'dart:math';
import '../../../core/constants/direction.dart';
import '../engine/pac_man_game.dart';

abstract class GhostStrategy {
  /// Returns the target tile the ghost should try to reach when in Chase mode
  Point<int> getChaseTarget(PacManGame game, Point<int> currentTile);
}

class BlinkyStrategy extends GhostStrategy {
  @override
  Point<int> getChaseTarget(PacManGame game, Point<int> currentTile) {
    // Blinky directly targets Pac-Man's current tile
    return game.player.currentTile;
  }
}

class PinkyStrategy extends GhostStrategy {
  @override
  Point<int> getChaseTarget(PacManGame game, Point<int> currentTile) {
    // Pinky targets 4 tiles ahead of Pac-Man's current direction
    final pTile = game.player.currentTile;
    final pDir = game.player.currentDirection;
    return _ahead(pTile, pDir, 4);
  }

  Point<int> _ahead(Point<int> tile, Direction dir, int n) {
    switch (dir) {
      case Direction.up: return Point(tile.x, tile.y - n);
      case Direction.down: return Point(tile.x, tile.y + n);
      case Direction.left: return Point(tile.x - n, tile.y);
      case Direction.right: return Point(tile.x + n, tile.y);
      case Direction.none: return tile;
    }
  }
}

class InkyStrategy extends GhostStrategy {
  @override
  Point<int> getChaseTarget(PacManGame game, Point<int> currentTile) {
    // Inky uses both Pac-Man and Blinky's positions.
    // 1. Select a pivot point 2 tiles ahead of Pac-Man.
    // 2. Draw a vector from Blinky to the pivot.
    // 3. Double that vector to get the final target.
    final pTile = game.player.currentTile;
    final pDir = game.player.currentDirection;
    
    final pivotX = pTile.x + (pDir == Direction.right ? 2 : pDir == Direction.left ? -2 : 0);
    final pivotY = pTile.y + (pDir == Direction.down ? 2 : pDir == Direction.up ? -2 : 0);
    
    final bTile = game.blinky.currentTile;
    
    final vectorX = pivotX - bTile.x;
    final vectorY = pivotY - bTile.y;
    
    return Point<int>(
      (bTile.x + 2 * vectorX).clamp(0, 27),
      (bTile.y + 2 * vectorY).clamp(0, 30),
    );
  }
}

class ClydeStrategy extends GhostStrategy {
  @override
  Point<int> getChaseTarget(PacManGame game, Point<int> currentTile) {
    // Clyde chases directly if > 8 tiles away, else retreats to his scatter corner (bottom left)
    final pTile = game.player.currentTile;
    final dist = sqrt(pow(currentTile.x - pTile.x, 2) + pow(currentTile.y - pTile.y, 2));
    
    if (dist > 8) {
      return pTile;
    } else {
      return const Point<int>(0, 30); // Scatter corner for Clyde
    }
  }
}
