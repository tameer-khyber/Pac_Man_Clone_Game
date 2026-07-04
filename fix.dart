import 'dart:io';

void main() {
  var file = File('lib/features/game/data/level_data.dart');
  var content = file.readAsStringSync();
  int count = 1;
  content = content.replaceAllMapped(RegExp(r'_level\$\{i\+1\}'), (match) {
    var res = '_level$count';
    count++;
    return res;
  });
  file.writeAsStringSync(content);
}
