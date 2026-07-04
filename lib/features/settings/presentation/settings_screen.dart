import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/game_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _soundEnabled;
  late bool _musicEnabled;
  late String _difficulty;

  @override
  void initState() {
    super.initState();
    _soundEnabled = GameSettings.soundEnabled;
    _musicEnabled = GameSettings.musicEnabled;
    _difficulty = GameSettings.difficulty;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('SETTINGS', style: TextStyle(fontFamily: 'Courier', fontWeight: FontWeight.bold, color: Colors.yellow)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.go('/'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          _buildToggle(
            title: 'SOUND EFFECTS',
            value: _soundEnabled,
            onChanged: (val) {
              setState(() => _soundEnabled = val);
              GameSettings.soundEnabled = val;
            },
          ),
          const SizedBox(height: 20),
          _buildToggle(
            title: 'MUSIC',
            value: _musicEnabled,
            onChanged: (val) {
              setState(() => _musicEnabled = val);
              GameSettings.musicEnabled = val;
            },
          ),
          const SizedBox(height: 40),
          const Text(
            'DIFFICULTY',
            style: TextStyle(color: Colors.yellow, fontSize: 20, fontFamily: 'Courier', fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildDiffBtn('easy', 'EASY'),
              _buildDiffBtn('medium', 'NORMAL'),
              _buildDiffBtn('hard', 'HARD'),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildToggle({required String title, required bool value, required ValueChanged<bool> onChanged}) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.blue.shade800, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SwitchListTile(
        title: Text(title, style: const TextStyle(color: Colors.white, fontFamily: 'Courier', fontSize: 18, fontWeight: FontWeight.bold)),
        value: value,
        onChanged: onChanged,
        activeColor: Colors.yellow,
        activeTrackColor: Colors.yellow.shade800,
        inactiveThumbColor: Colors.grey,
        inactiveTrackColor: Colors.grey.shade800,
      ),
    );
  }

  Widget _buildDiffBtn(String id, String label) {
    final bool selected = _difficulty == id;
    return GestureDetector(
      onTap: () {
        setState(() => _difficulty = id);
        GameSettings.difficulty = id;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? Colors.yellow : Colors.transparent,
          border: Border.all(color: selected ? Colors.yellow : Colors.blue.shade800, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : Colors.white,
            fontFamily: 'Courier',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
