import 'dart:io';
import 'dart:typed_data';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/audio_service.dart';

final GetIt locator = GetIt.instance;

Future<void> _openBoxSafely(String name) async {
  // If already open (e.g., hot-restart), nothing to do
  if (Hive.isBoxOpen(name)) return;

  try {
    await Hive.openBox<dynamic>(name);
  } catch (e) {
    print('Warning: Could not open Hive box $name: $e');
    // Fallback: Open as an in-memory box so the app doesn't crash when calling Hive.box()
    await Hive.openBox<dynamic>(name, bytes: Uint8List(0));
  }
}

Future<void> setupDependencies() async {
  try {
    await Hive.initFlutter();
    await _openBoxSafely('settings');
    await _openBoxSafely('highscores');
  } catch (e) {
    print('Warning: Hive initialization failed: $e');
  }

  // Register Services
  if (!locator.isRegistered<AudioService>()) {
    locator.registerLazySingleton<AudioService>(() => AudioServiceImpl());
  }
}

