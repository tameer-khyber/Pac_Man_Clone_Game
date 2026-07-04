import 'dart:collection';
import 'dart:math';

class LevelValidationResult {
  final bool isValid;
  final List<String> errors;

  LevelValidationResult(this.isValid, this.errors);
}

class LevelValidator {
  /// Validates a maze matrix.
  /// 0 = Empty
  /// 1 = Wall
  /// 2 = Pellet
  /// 3 = Power Pellet
  /// 4 = Gate
  /// 5 = Ghost House
  static LevelValidationResult validate(List<List<int>> level) {
    List<String> errors = [];

    if (level.isEmpty || level[0].isEmpty) {
      return LevelValidationResult(false, ['Level is empty']);
    }

    int height = level.length;
    int width = level[0].length;

    // Check rectangularity
    for (int y = 0; y < height; y++) {
      if (level[y].length != width) {
        errors.add('Row $y has invalid width (${level[y].length} instead of $width)');
      }
    }

    if (errors.isNotEmpty) return LevelValidationResult(false, errors);

    // 1. Check Tunnel Alignment
    for (int y = 0; y < height; y++) {
      bool leftOpen = level[y][0] != 1;
      bool rightOpen = level[y][width - 1] != 1;
      if (leftOpen != rightOpen) {
        errors.add('Tunnel misalignment on row $y: left=$leftOpen, right=$rightOpen');
      }
    }
    
    // Check Top/Bottom Alignment
    for (int x = 0; x < width; x++) {
      bool topOpen = level[0][x] != 1;
      bool bottomOpen = level[height - 1][x] != 1;
      if (topOpen != bottomOpen) {
        errors.add('Tunnel misalignment on col $x: top=$topOpen, bottom=$bottomOpen');
      }
    }

    // 2. Connectivity (Flood Fill)
    int requiredPassable = 0;
    Point<int>? startNode;

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        int cell = level[y][x];
        if (cell >= 2 && cell <= 5) {
          requiredPassable++;
          startNode ??= Point(x, y);
        }
      }
    }

    if (startNode == null) {
      errors.add('Level has no gameplay tiles.');
      return LevelValidationResult(false, errors);
    }

    Set<Point<int>> visited = {};
    Queue<Point<int>> queue = Queue()..add(startNode);
    visited.add(startNode);

    while (queue.isNotEmpty) {
      Point<int> current = queue.removeFirst();

      List<Point<int>> neighbors = [
        Point(current.x, current.y - 1),
        Point(current.x, current.y + 1),
        Point(current.x - 1, current.y),
        Point(current.x + 1, current.y),
      ];

      for (Point<int> n in neighbors) {
        // Handle wrap around
        int nx = n.x;
        int ny = n.y;

        if (nx < 0) nx = width - 1;
        if (nx >= width) nx = 0;
        
        if (ny < 0) ny = height - 1;
        if (ny >= height) ny = 0;

        if (level[ny][nx] != 1) {
          Point<int> nextPt = Point(nx, ny);
          if (!visited.contains(nextPt)) {
            visited.add(nextPt);
            queue.add(nextPt);
          }
        }
      }
    }

    int visitedRequired = 0;
    for (var v in visited) {
      int cell = level[v.y][v.x];
      if (cell >= 2 && cell <= 5) {
        visitedRequired++;
      }
    }

    if (visitedRequired != requiredPassable) {
      errors.add('Not all gameplay tiles are connected. Visited $visitedRequired out of $requiredPassable.');
    }
    
    // 3. Verify Ghost House exists and has a gate
    bool hasHouse = false;
    bool hasGate = false;
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        if (level[y][x] == 5) hasHouse = true;
        if (level[y][x] == 4) hasGate = true;
      }
    }
    if (!hasHouse) errors.add('Level has no ghost house (tile 5).');
    if (!hasGate) errors.add('Level has no ghost house gate (tile 4).');

    return LevelValidationResult(errors.isEmpty, errors);
  }
}
