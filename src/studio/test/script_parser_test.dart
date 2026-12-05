import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_drama_studio/models/production.dart';
import 'package:qtcloud_drama_studio/services/script_parser.dart';

void main() {
  test('按场次头拆场，取第一行做片名', () {
    final Production production = parseScript(demoScript);

    expect(production.title, '雨夜便利店');
    expect(production.scenes.length, 4);
    expect(production.scenes.first.number, 1);
    expect(production.scenes.first.heading, contains('内景'));
  });

  test('场内按段落拆镜，角色段落记成台词', () {
    final Production production = parseScript(demoScript);
    final Scene scene2 = production.scenes[1];

    expect(scene2.shots, isNotEmpty);
    expect(scene2.shots.any((Shot s) => s.dialogue.contains('有伞吗？')), isTrue);
    expect(scene2.shots.any((Shot s) => s.action.contains('湿透的男人')), isTrue);
  });

  test('秒数按四字一秒粗估并夹在 3–15 秒', () {
    final Production production = parseScript(demoScript);
    for (final Scene scene in production.scenes) {
      for (final Shot shot in scene.shots) {
        expect(shot.seconds, greaterThanOrEqualTo(3));
        expect(shot.seconds, lessThanOrEqualTo(15));
      }
    }
  });

  test('没有场次头时产出空制作单', () {
    final Production production = parseScript('一段没有场次头的文字。');
    expect(production.isEmpty, isTrue);
  });
}
