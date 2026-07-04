import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

abstract class AudioService {
  Future<void> initialize();
  void playChomp();
  void playDeath();
  void playEatGhost();
  void playPowerPellet();
}

class AudioServiceImpl implements AudioService {
  bool _isInitialized = false;

  @override
  Future<void> initialize() async {
    try {
      // Pre-load audio files if they exist
      // await FlameAudio.audioCache.loadAll([
      //   'chomp.wav',
      //   'death.wav',
      //   'eat_ghost.wav',
      //   'power_pellet.wav',
      // ]);
      _isInitialized = true;
    } catch (e) {
      debugPrint('Audio initialization failed. Make sure files exist in assets/audio/: $e');
    }
  }

  @override
  void playChomp() {
    _playSound('chomp.wav');
  }

  @override
  void playDeath() {
    _playSound('death.wav');
  }

  @override
  void playEatGhost() {
    _playSound('eat_ghost.wav');
  }

  @override
  void playPowerPellet() {
    _playSound('power_pellet.wav');
  }

  void _playSound(String file) {
    if (!_isInitialized) return;
    try {
      FlameAudio.play(file);
    } catch (e) {
      debugPrint('Failed to play $file: $e');
    }
  }
}
