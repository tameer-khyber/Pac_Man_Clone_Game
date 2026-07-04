import 'dart:io';

import 'lib/features/game/levels/level_validator.dart';

void main() {
  String baseLayout = '''
1111111111111111111111111111
1222222222222112222222222221
1211112111112112111112111121
1311112111112112111112111131
1211112111112112111112111121
1222222222222222222222222221
1211112112111111112112111121
1211112112111111112112111121
1222222112222112222112222221
1111112111110110111112111111
0000012111110110111112100000
0000012110000000000112100000
0000012110111441110112100000
1111112110155555510112111111
0000002000155555510002000000
1111112110155555510112111111
0000012110111111110112100000
0000012110000000000112100000
0000012110111111110112100000
1111112110111111110112111111
1222222222222112222222222221
1211112111112112111112111121
1211112111112112111112111121
1322112222222002222222112231
1112112112111111112112112111
1112112112111111112112112111
1222222112222112222112222221
1211111111112112111111111121
1211111111112112111111111121
1222222222222222222222222221
1111111111111111111111111111
''';

  List<List<int>> parse(String s) {
    return s.trim().split('\n').map((line) => line.trim().split('').map(int.parse).toList()).toList();
  }

  void openHorizontal(List<List<int>> level, int row) {
    for (int x = 0; x <= 5; x++) level[row][x] = 0;
    for (int x = 22; x < 28; x++) level[row][x] = 0;
    // Connect outer tunnel to the inner maze pathway
    if (level[row][6] == 1) level[row][6] = 2;
    if (level[row][21] == 1) level[row][21] = 2;
  }
  
  void openVertical(List<List<int>> level, int col) {
    for (int y = 0; y <= 4; y++) level[y][col] = 0;
    for (int y = 26; y < 31; y++) level[y][col] = 0;
    if (level[5][col] == 1) level[5][col] = 2;
    if (level[25][col] == 1) level[25][col] = 2;
  }
  
  void closeHorizontal(List<List<int>> level, int row) {
    level[row][0] = 1;
    level[row][27] = 1;
  }

  // Generate the 8 levels
  List<List<List<int>>> levels = [];
  
  for (int i = 0; i < 8; i++) {
    var l = parse(baseLayout);
    levels.add(l);
  }

  // Level 1: L=2, R=2
  openHorizontal(levels[0], 5);
  openHorizontal(levels[0], 14);

  // Level 2: L=4, R=4, T=3, B=3
  openHorizontal(levels[1], 5);
  openHorizontal(levels[1], 10);
  openHorizontal(levels[1], 14);
  openHorizontal(levels[1], 20);
  openVertical(levels[1], 6);
  openVertical(levels[1], 13);
  openVertical(levels[1], 21);

  // Level 3: Fortress (0 openings)
  closeHorizontal(levels[2], 14);

  // Level 4: 2 Giant power pellets, L=2, R=2, T=1, B=1. Wider corridors (we just remove some inner walls)
  openHorizontal(levels[3], 5);
  openHorizontal(levels[3], 14);
  openVertical(levels[3], 13);
  levels[3][3][1] = 2; // remove 2 power pellets
  levels[3][3][26] = 2;
  
  // Level 5: L=3, R=3, T=2, B=2
  openHorizontal(levels[4], 5);
  openHorizontal(levels[4], 14);
  openHorizontal(levels[4], 20);
  openVertical(levels[4], 6);
  openVertical(levels[4], 21);
  
  // Level 6: L=1, R=1, T=1, B=1
  openHorizontal(levels[5], 14);
  openVertical(levels[5], 13);
  
  // Level 7: L=2, R=2, T=2, B=2
  openHorizontal(levels[6], 5);
  openHorizontal(levels[6], 14);
  openVertical(levels[6], 6);
  openVertical(levels[6], 21);
  
  // Level 8: Master Challenge (0 openings)
  closeHorizontal(levels[7], 14);
  
  // Validate all
  for (int i = 0; i < 8; i++) {
    var res = LevelValidator.validate(levels[i]);
    if (!res.isValid) {
      print('Level ${i+1} INVALID: ${res.errors}');
    } else {
      print('Level ${i+1} Valid.');
    }
  }

  // Write to level_data.dart
  StringBuffer sb = StringBuffer();
  sb.writeln('class LevelData {');
  sb.writeln('  static const int tileSize = 16;');
  sb.writeln('  static List<List<int>> getLevel(int index) {');
  sb.writeln('    final maps = [_level1, _level2, _level3, _level4, _level5, _level6, _level7, _level8];');
  sb.writeln('    if (index < 0 || index >= maps.length) return maps[0].map((r) => List<int>.from(r)).toList();');
  sb.writeln('    return maps[index].map((r) => List<int>.from(r)).toList();');
  sb.writeln('  }');
  sb.writeln('  static List<List<int>> get newLevel1 => getLevel(0);');
  
  for (int i = 0; i < 8; i++) {
    sb.writeln('  static const List<List<int>> _level\${i+1} = [');
    for (var row in levels[i]) {
      sb.writeln('    [${row.join(', ')}],');
    }
    sb.writeln('  ];');
  }
  sb.writeln('}');
  
  File('lib/features/game/data/level_data.dart').writeAsStringSync(sb.toString());
  print('Wrote level_data.dart successfully.');
}
