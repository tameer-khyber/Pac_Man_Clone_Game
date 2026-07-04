import 'package:hive_flutter/hive_flutter.dart';

/// A single high-score entry.
class HighScoreEntry {
  const HighScoreEntry({required this.score, required this.date});
  final int score;
  final String date; // ISO-8601 string
}

/// Persists and retrieves top-10 scores using Hive.
class HighScoreService {
  static Box<dynamic> get _box => Hive.box('highscores');

  /// Returns scores sorted descending by score (up to 10).
  static List<HighScoreEntry> getScores() {
    final raw = _box.get('scores', defaultValue: <dynamic>[]) as List<dynamic>;
    return raw
        .map((e) {
          final m = e as Map;
          return HighScoreEntry(
            score: (m['score'] as num).toInt(),
            date: m['date'] as String,
          );
        })
        .toList();
  }

  static void addScore(int score) {
    if (score <= 0) return;
    final existing = getScores()
        .map((e) => {'score': e.score, 'date': e.date})
        .toList();
    existing.add({
      'score': score,
      'date': DateTime.now().toIso8601String(),
    });
    existing.sort(
        (a, b) => (b['score'] as int).compareTo(a['score'] as int));
    if (existing.length > 10) existing.removeRange(10, existing.length);
    _box.put('scores', existing);
  }

  static int getHighScore() {
    final scores = getScores();
    return scores.isEmpty ? 0 : scores.first.score;
  }

  static void clearScores() => _box.delete('scores');
}
