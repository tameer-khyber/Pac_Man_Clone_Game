import 'dart:math';

class AStarNode {
  final Point<int> position;
  final AStarNode? parent;
  final double g; // Cost from start to this node
  final double h; // Heuristic cost from this node to target
  
  double get f => g + h; // Total cost

  AStarNode(this.position, this.parent, this.g, this.h);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AStarNode &&
          runtimeType == other.runtimeType &&
          position == other.position;

  @override
  int get hashCode => position.hashCode;
}

class AStarPathfinder {
  /// Finds the shortest path from start to target.
  /// Returns a list of points representing the path (excluding the start point).
  /// If no path is found, returns an empty list.
  static List<Point<int>> findPath(
      List<List<int>> mapState, Point<int> start, Point<int> target, bool isEaten) {
    if (start == target) return [];

    final width = mapState[0].length;
    final height = mapState.length;

    // A fast way to check if a tile is passable
    bool isPassable(Point<int> pt) {
      // Handle tunnel wrapping
      int y = pt.y;
      if (y < 0) y = height - 1;
      if (y >= height) y = 0;

      int x = pt.x;
      if (x < 0) x = width - 1;
      if (x >= width) x = 0;

      final cell = mapState[y][x];
      
      if (cell == 1) return false; // Wall
      if (cell == 4) return isEaten; // Gate only passable if eaten
      if (cell == 5) return isEaten; // Ghost house interior only passable if eaten
      return true;
    }

    // Heuristic: Manhattan distance, considering tunnel wraps!
    double heuristic(Point<int> a, Point<int> b) {
      int dx = (a.x - b.x).abs();
      // Tunnel shortcut logic
      if (dx > width / 2) dx = width - dx;
      
      int dy = (a.y - b.y).abs();
      if (dy > height / 2) dy = height - dy;
      
      return (dx + dy).toDouble();
    }

    final openSet = <AStarNode>[];
    final closedSet = <Point<int>>{};

    openSet.add(AStarNode(start, null, 0, heuristic(start, target)));

    while (openSet.isNotEmpty) {
      // Find node with lowest F score
      openSet.sort((a, b) => a.f.compareTo(b.f));
      final current = openSet.removeAt(0);

      if (current.position == target) {
        // Build path backwards
        final path = <Point<int>>[];
        AStarNode? node = current;
        while (node != null && node.position != start) {
          path.insert(0, node.position);
          node = node.parent;
        }
        return path;
      }

      closedSet.add(current.position);

      final neighbors = [
        Point(current.position.x, current.position.y - 1), // Up
        Point(current.position.x - 1, current.position.y), // Left
        Point(current.position.x, current.position.y + 1), // Down
        Point(current.position.x + 1, current.position.y), // Right
      ];

      for (var n in neighbors) {
        // Handle wrap
        if (n.x < 0) n = Point(width - 1, n.y);
        else if (n.x >= width) n = Point(0, n.y);

        if (n.y < 0) n = Point(n.x, height - 1);
        else if (n.y >= height) n = Point(n.x, 0);

        if (!isPassable(n) || closedSet.contains(n)) continue;

        // In classic Pac-Man, ghosts can't reverse direction unless changing modes.
        // We enforce this at the ghost component level, but A* shouldn't care about it
        // since A* plans the entire route.

        final tentativeG = current.g + 1;
        final existingNodeIdx = openSet.indexWhere((node) => node.position == n);

        if (existingNodeIdx == -1) {
          openSet.add(AStarNode(n, current, tentativeG, heuristic(n, target)));
        } else {
          final existingNode = openSet[existingNodeIdx];
          if (tentativeG < existingNode.g) {
            openSet[existingNodeIdx] = AStarNode(n, current, tentativeG, existingNode.h);
          }
        }
      }
    }

    // No path found
    return [];
  }
}
