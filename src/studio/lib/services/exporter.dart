import '../models/production.dart';

/// 导出镜头表：按场次分组，一场一表，可直接打印或交给拍摄。
String exportMarkdown(Production production) {
  final StringBuffer buffer = StringBuffer()
    ..writeln('# ${production.title} · 镜头表')
    ..writeln()
    ..writeln(
      '共 ${production.scenes.length} 场 / ${production.totalShots} 镜 / '
      '${timecode(production.totalSeconds)}（${production.totalSeconds}″）',
    );

  int offset = 0;
  int shotNo = 0;
  for (final Scene scene in production.scenes) {
    buffer
      ..writeln()
      ..writeln('## 场 ${scene.number}　${scene.heading}')
      ..writeln()
      ..writeln(
        '推进句：${scene.progress.trim().isEmpty ? '（未填）' : scene.progress.trim()}',
      )
      ..writeln()
      ..writeln(
        '读稿标记：${scene.readMark.label}　｜　'
        '成片 ${timecode(offset)}–${timecode(offset + scene.seconds)}　｜　'
        '${scene.shots.length} 镜',
      )
      ..writeln()
      ..writeln('| 镜 | 景别 | 秒 | 画面／台词 | 资产 | 状态 |')
      ..writeln('| --- | --- | --- | --- | --- | --- |');
    for (final Shot shot in scene.shots) {
      shotNo++;
      final List<String> parts = <String>[
        if (shot.action.trim().isNotEmpty) shot.action.trim(),
        if (shot.dialogue.trim().isNotEmpty) shot.dialogue.trim(),
      ];
      final String body = parts.isEmpty ? '—' : _cell(parts.join('　'));
      final String asset = shot.asset.trim().isEmpty
          ? '—'
          : _cell(shot.asset.trim());
      buffer.writeln(
        '| $shotNo | ${shot.framing} | ${shot.seconds}″ | '
        '$body | $asset | ${shot.status.label} |',
      );
    }
    offset += scene.seconds;
  }
  return buffer.toString();
}

String _cell(String text) =>
    text.replaceAll('|', '｜').replaceAll(RegExp(r'\r?\n'), '　');
