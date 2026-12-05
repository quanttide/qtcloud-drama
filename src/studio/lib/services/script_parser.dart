import '../models/production.dart';

/// 场次头形如「**1　外景　火车站附近街道 ／ 沙发咖啡门外　日　雨**」。
final RegExp _headingRe = RegExp(r'^\*\*\s*(\d+)[\s　]+(.+?)\s*\*\*$');

/// 角色行形如「**陆知微**」。
final RegExp _speakerRe = RegExp(r'^\*\*(.+?)\*\*$');

/// 把剧本文本拆成场次，每场再按段落拆成镜头草稿。
///
/// 第一行 `# 片名` 作制作单标题；场次头之间按空行分段，每段一镜。
Production parseScript(String text) {
  final List<String> lines = text.split(RegExp(r'\r?\n'));
  final List<Scene> scenes = <Scene>[];
  String title = '未命名制作单';
  String? heading;
  int number = 0;
  final List<String> buffer = <String>[];

  void flush() {
    if (heading == null) return;
    scenes.add(_buildScene(number, heading, buffer));
    buffer.clear();
  }

  for (final String raw in lines) {
    final String line = raw.trim();
    if (heading == null && line.startsWith('# ') && title == '未命名制作单') {
      title = line.substring(2).trim();
      continue;
    }
    final RegExpMatch? match = _headingRe.firstMatch(line);
    if (match != null) {
      flush();
      number = int.parse(match.group(1)!);
      heading = match.group(2)!;
      continue;
    }
    if (heading != null) {
      buffer.add(line);
    }
  }
  flush();

  return Production(title: title, scenes: scenes);
}

Scene _buildScene(int number, String heading, List<String> lines) {
  final List<Shot> shots = <Shot>[];
  final List<String> paragraph = <String>[];

  void flushParagraph() {
    final List<String> rows = paragraph
        .where((String l) => l.trim().isNotEmpty)
        .toList();
    paragraph.clear();
    if (rows.isEmpty) return;

    final RegExpMatch? speaker = _speakerRe.firstMatch(rows.first);
    if (speaker != null) {
      final String name = speaker.group(1)!;
      final String speech = rows.skip(1).join();
      shots.add(
        Shot(
          framing: '中近',
          seconds: _secondsOf(speech.isEmpty ? name : speech),
          action: '',
          dialogue: speech.isEmpty ? name : '$name：$speech',
        ),
      );
      return;
    }
    final String body = rows.join('\n');
    shots.add(Shot(framing: '中景', seconds: _secondsOf(body), action: body));
  }

  for (final String line in lines) {
    if (line.isEmpty) {
      flushParagraph();
    } else {
      paragraph.add(line);
    }
  }
  flushParagraph();

  return Scene(number: number, heading: heading, shots: shots);
}

/// 粗估秒数：按四字一秒折算，夹在 3–15 秒之间。用户可以改。
int _secondsOf(String text) {
  final int chars = text.replaceAll(RegExp(r'\s'), '').length;
  final int seconds = (chars / 4).ceil();
  return seconds.clamp(3, 15);
}

/// 载入示例用的短剧本。
const String demoScript = '''
# 雨夜便利店

**1　内景　便利店　夜　雨**

雨点砸在玻璃门上。值夜班的店员趴在柜台后面，手机屏幕的光照着她的脸。

**2　内景　便利店　收银台　连续**

一个湿透的男人推门进来，风把门上的铃铛拽响了两下。他径直走到柜台前。

**男人**
有伞吗？

**店员**
卖完了。

**3　内景　便利店　货架通道　连续**

男人转身，货架上一排空掉的挂钩。他站了一会儿，抬手把湿透的头发往后拨。

**店员**
（画外）门口那把是我的。你要是不嫌弃。

**4　外景　便利店门外　夜　雨**

他拿起那把旧伞，撑开，骨架断了一根。他还是走进了雨里。

**淡出。**
''';
