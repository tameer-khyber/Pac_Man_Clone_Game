import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/high_score_service.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scores = HighScoreService.getScores();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('HIGH SCORES', style: TextStyle(fontFamily: 'Courier', fontWeight: FontWeight.bold, color: Colors.yellow)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.go('/'),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: scores.isEmpty
            ? const Center(
                child: Text('NO SCORES YET', style: TextStyle(color: Colors.white54, fontFamily: 'Courier', fontSize: 24)),
              )
            : ListView.builder(
                itemCount: scores.length,
                itemBuilder: (context, index) {
                  final entry = scores[index];
                  final date = DateTime.parse(entry.date);
                  final formattedDate = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                  
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${index + 1}. $formattedDate',
                          style: const TextStyle(color: Colors.white70, fontFamily: 'Courier', fontSize: 18),
                        ),
                        Text(
                          '${entry.score}',
                          style: const TextStyle(color: Colors.yellow, fontFamily: 'Courier', fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
