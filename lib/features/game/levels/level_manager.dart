import '../data/level_data.dart';

class LevelManager {
  int _currentLevelIndex = 0;

  int get currentLevelIndex => _currentLevelIndex;

  /// Retrieves the map for the current level (loops back to Level 1 after 8)
  List<List<int>> get currentMap {
    return LevelData.getLevel(_currentLevelIndex % 8);
  }

  /// Advances to the next level
  void nextLevel() {
    _currentLevelIndex++;
  }

  /// Resets to the first level
  void reset() {
    _currentLevelIndex = 0;
  }
}
