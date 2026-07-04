enum Direction {
  up,
  down,
  left,
  right,
  none,
}

extension DirectionExtension on Direction {
  bool get isVertical => this == Direction.up || this == Direction.down;
  bool get isHorizontal => this == Direction.left || this == Direction.right;
  
  bool isOpposite(Direction other) {
    if (this == Direction.up && other == Direction.down) {
      return true;
    }
    if (this == Direction.down && other == Direction.up) {
      return true;
    }
    if (this == Direction.left && other == Direction.right) {
      return true;
    }
    if (this == Direction.right && other == Direction.left) {
      return true;
    }
    return false;
  }
}
