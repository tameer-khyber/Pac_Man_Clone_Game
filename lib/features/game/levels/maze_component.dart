import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../data/level_data.dart';
import '../engine/pac_man_game.dart';

class MazeComponent extends PositionComponent with HasGameReference<PacManGame> {
  MazeComponent() {
    // The maze's size is width (28 tiles) * tileSize, height (31 tiles) * tileSize
    width = LevelData.newLevel1[0].length * LevelData.tileSize.toDouble();
    height = LevelData.newLevel1.length * LevelData.tileSize.toDouble();
  }

  ui.Picture? _cachedMazePicture;

  @override
  Future<void> onLoad() async {
    super.onLoad();
    _generateMaze();
  }

  void reload() {
    removeAll(children);
    game.pellets.clear();
    _cachedMazePicture?.dispose();
    _cachedMazePicture = null;
    _generateMaze();
  }

  void _generateMaze() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paintWall = Paint()..color = Colors.blue.shade800;
    final paintGate = Paint()..color = Colors.white;
    final paintPellet = Paint()..color = Colors.yellow.shade200;
    final paintPowerPellet = Paint()..color = Colors.yellow;

    const double t = LevelData.tileSize * 1.0;

    for (int y = 0; y < game.mapState.length; y++) {
      for (int x = 0; x < game.mapState[y].length; x++) {
        final cell = game.mapState[y][x];
        final rect = Rect.fromLTWH(x * t, y * t, t, t);

        if (cell == 1) {
          // Wall
          canvas.drawRect(rect, paintWall);
        } else if (cell == 2) {
          // Pellet
          final pellet = PelletBlock(
              Rect.fromCenter(center: rect.center, width: 4, height: 4),
              paintPellet);
          game.pellets[Point(x, y)] = pellet;
          add(pellet);
        } else if (cell == 3) {
          // Power Pellet
          final powerPellet = PelletBlock(
              Rect.fromCenter(center: rect.center, width: 10, height: 10),
              paintPowerPellet);
          game.pellets[Point(x, y)] = powerPellet;
          add(powerPellet);
        } else if (cell == 4) {
          // Gate
          canvas.drawRect(Rect.fromLTWH(x * t, y * t + t / 2 - 2, t, 4), paintGate);
        }
      }
    }
    
    _cachedMazePicture = recorder.endRecording();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_cachedMazePicture != null) {
      canvas.drawPicture(_cachedMazePicture!);
    }
  }
}

// RectangleBlock removed as it is now cached in _cachedMazePicture

class PelletBlock extends PositionComponent {
  PelletBlock(this.rect, this.paintObj) {
    position = Vector2(rect.left, rect.top);
    size = Vector2(rect.width, rect.height);
  }

  final Rect rect;
  final Paint paintObj;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawOval(Rect.fromLTWH(0, 0, size.x, size.y), paintObj);
  }
}
