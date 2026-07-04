import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

class FloatingTextComponent extends TextComponent {
  FloatingTextComponent(String text, Vector2 startPosition, {Color color = Colors.white})
      : super(
          text: text,
          position: startPosition,
          textRenderer: TextPaint(
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFamily: 'Courier',
            ),
          ),
        ) {
    anchor = Anchor.center;
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();

    // Float up 30 pixels over 1 second
    add(
      MoveByEffect(
        Vector2(0, -30),
        EffectController(duration: 1.0, curve: Curves.easeOut),
      ),
    );

    // Remove after 1 second
    add(
      RemoveEffect(
        delay: 1.0,
      ),
    );
  }
}

class ParticleManager {
  static void spawnScore(World world, int score, Vector2 position, {Color color = Colors.cyanAccent}) {
    final text = FloatingTextComponent(score.toString(), position, color: color);
    world.add(text);
  }

  static void spawnConfetti(World world) {
    // Basic confetti effect
    for (int i = 0; i < 50; i++) {
      world.add(
        RectangleComponent(
          position: Vector2(224, 248), // Center of the screen (28*16/2, 31*16/2)
          size: Vector2(4, 4),
          paint: Paint()..color = Colors.accents[i % Colors.accents.length],
        )..add(
            MoveByEffect(
              Vector2((i % 10 - 5) * 50.0, (i ~/ 10 - 5) * 50.0),
              EffectController(duration: 2.0, curve: Curves.easeOut),
            ),
          )
        ..add(
            RemoveEffect(delay: 2.0),
          ),
      );
    }
  }
}
