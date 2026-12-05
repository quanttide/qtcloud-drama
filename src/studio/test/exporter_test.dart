import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_drama_studio/models/production.dart';
import 'package:qtcloud_drama_studio/services/exporter.dart';
import 'package:qtcloud_drama_studio/services/script_parser.dart';

void main() {
  test('导出按场次分组，带推进句、读稿标记、成片时间码与镜头表', () {
    final Production production = parseScript(demoScript);
    final Scene scene = production.scenes.first;
    scene.progress = '立住雨夜与店员';
    scene.readMark = ReadMark.hold;

    final String markdown = exportMarkdown(production);

    expect(markdown, contains('# 雨夜便利店 · 镜头表'));
    expect(markdown, contains('## 场 1'));
    expect(markdown, contains('推进句：立住雨夜与店员'));
    expect(markdown, contains('读稿标记：停住'));
    expect(markdown, contains('| 镜 | 景别 | 秒 |'));
    expect(markdown, contains('成片 00:00–'));
  });

  test('未填推进句标未填，竖线与换行不进坏表', () {
    final Production production = parseScript(demoScript);
    production.scenes.first.shots.first.action = 'a|b\nc';

    final String markdown = exportMarkdown(production);

    expect(markdown, contains('推进句：（未填）'));
    expect(markdown, isNot(contains('a|b')));
    expect(markdown, contains('a｜b'));
  });

  test('时间码按秒数累加', () {
    expect(timecode(0), '00:00');
    expect(timecode(93), '01:33');
    expect(timecode(3661), '61:01');
  });
}
