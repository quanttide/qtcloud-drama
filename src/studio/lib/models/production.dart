/// 制作单数据模型：一部剧一条制作单，场次是行，镜头是场次下的子行。
library;

/// 镜头的四种状态。
enum ShotStatus {
  pending('待定'),
  toShoot('待拍'),
  shot('已拍'),
  approved('已过');

  const ShotStatus(this.label);

  final String label;
}

/// 读稿标记：读一遍剧本时这一场给人的反应。
enum ReadMark {
  fastForward('想快进'),
  flat('平'),
  hold('停住');

  const ReadMark(this.label);

  final String label;
}

/// 一镜：景别、预估秒数、画面动作、台词、资产引用、状态。
class Shot {
  Shot({
    required this.framing,
    required this.seconds,
    required this.action,
    this.dialogue = '',
    this.asset = '',
    this.status = ShotStatus.pending,
  });

  String framing;
  int seconds;
  String action;
  String dialogue;
  String asset;
  ShotStatus status;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'framing': framing,
    'seconds': seconds,
    'action': action,
    'dialogue': dialogue,
    'asset': asset,
    'status': status.name,
  };

  factory Shot.fromJson(Map<String, dynamic> json) => Shot(
    framing: json['framing'] as String? ?? '中景',
    seconds: (json['seconds'] as num?)?.toInt() ?? 8,
    action: json['action'] as String? ?? '',
    dialogue: json['dialogue'] as String? ?? '',
    asset: json['asset'] as String? ?? '',
    status: ShotStatus.values.firstWhere(
      (ShotStatus s) => s.name == json['status'],
      orElse: () => ShotStatus.pending,
    ),
  );
}

/// 一场：场次头、推进句、读稿标记、镜头列表。
class Scene {
  Scene({
    required this.number,
    required this.heading,
    List<Shot>? shots,
    this.progress = '',
    this.readMark = ReadMark.flat,
  }) : shots = shots ?? <Shot>[];

  final int number;
  final String heading;
  String progress;
  ReadMark readMark;
  final List<Shot> shots;

  int get seconds => shots.fold<int>(0, (int sum, Shot s) => sum + s.seconds);

  Map<ShotStatus, int> get statusCounts {
    final counts = <ShotStatus, int>{};
    for (final shot in shots) {
      counts[shot.status] = (counts[shot.status] ?? 0) + 1;
    }
    return counts;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'number': number,
    'heading': heading,
    'progress': progress,
    'readMark': readMark.name,
    'shots': shots.map((Shot s) => s.toJson()).toList(),
  };

  factory Scene.fromJson(Map<String, dynamic> json) => Scene(
    number: (json['number'] as num?)?.toInt() ?? 1,
    heading: json['heading'] as String? ?? '',
    progress: json['progress'] as String? ?? '',
    readMark: ReadMark.values.firstWhere(
      (ReadMark m) => m.name == json['readMark'],
      orElse: () => ReadMark.flat,
    ),
    shots: (json['shots'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => Shot.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// 一部片的制作单。
class Production {
  Production({this.title = '未命名制作单', List<Scene>? scenes})
    : scenes = scenes ?? <Scene>[];

  String title;
  final List<Scene> scenes;

  int get totalShots =>
      scenes.fold<int>(0, (int sum, Scene s) => sum + s.shots.length);

  int get totalSeconds =>
      scenes.fold<int>(0, (int sum, Scene s) => sum + s.seconds);

  bool get isEmpty => scenes.isEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'title': title,
    'scenes': scenes.map((Scene s) => s.toJson()).toList(),
  };

  factory Production.fromJson(Map<String, dynamic> json) => Production(
    title: json['title'] as String? ?? '未命名制作单',
    scenes: (json['scenes'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic e) => Scene.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// 片单里的一行。
class ProductionSummary {
  const ProductionSummary({
    required this.id,
    required this.title,
    required this.scenes,
    required this.shots,
    required this.seconds,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final int scenes;
  final int shots;
  final int seconds;
  final String updatedAt;

  factory ProductionSummary.fromJson(Map<String, dynamic> json) =>
      ProductionSummary(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '未命名制作单',
        scenes: (json['scenes'] as num?)?.toInt() ?? 0,
        shots: (json['shots'] as num?)?.toInt() ?? 0,
        seconds: (json['seconds'] as num?)?.toInt() ?? 0,
        updatedAt: json['updatedAt'] as String? ?? '',
      );
}

/// 秒数转 mm:ss 时间码。
String timecode(int seconds) {
  final int safe = seconds < 0 ? 0 : seconds;
  final String mm = (safe ~/ 60).toString().padLeft(2, '0');
  final String ss = (safe % 60).toString().padLeft(2, '0');
  return '$mm:$ss';
}
