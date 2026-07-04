import 'package:hive_flutter/hive_flutter.dart';

/// Persistent game settings backed by Hive.
class GameSettings {
  static Box<dynamic> get _box => Hive.box('settings');

  // ── Sound ──────────────────────────────────────────────────────────────────
  static bool get soundEnabled =>
      _box.get('soundEnabled', defaultValue: true) as bool;
  static set soundEnabled(bool v) => _box.put('soundEnabled', v);

  static bool get musicEnabled =>
      _box.get('musicEnabled', defaultValue: true) as bool;
  static set musicEnabled(bool v) => _box.put('musicEnabled', v);

  // ── Difficulty ─────────────────────────────────────────────────────────────
  /// 'easy' | 'medium' | 'hard'
  static String get difficulty =>
      _box.get('difficulty', defaultValue: 'medium') as String;
  static set difficulty(String v) => _box.put('difficulty', v);

  static double get ghostSpeedMultiplier {
    switch (difficulty) {
      case 'easy':
        return 0.70;
      case 'hard':
        return 1.30;
      default:
        return 1.00;
    }
  }
}
