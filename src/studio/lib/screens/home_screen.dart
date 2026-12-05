import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/production.dart';
import '../services/exporter.dart';
import '../services/production_store.dart';
import '../services/script_parser.dart';
import 'scene_screen.dart';

/// 制作单总览：场次是行，逐场填推进句与读稿标记，进镜头编辑。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ProductionStore _store = ProductionStore();
  Production _production = Production();
  Timer? _saveTimer;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final Production? loaded = await _store.load();
    if (!mounted) return;
    setState(() {
      if (loaded != null) _production = loaded;
      _loaded = true;
    });
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), () {
      _store.save(_production);
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _import() async {
    final TextEditingController controller = TextEditingController();
    final String? text = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('导入剧本'),
        content: SizedBox(
          width: 640,
          child: TextField(
            controller: controller,
            maxLines: 14,
            minLines: 8,
            decoration: const InputDecoration(
              hintText:
                  '粘贴剧本。场次头形如 **1　外景　地点　日**，'
                  '第一行 # 片名 作制作单标题。',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => controller.text = demoScript,
            child: const Text('载入示例'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('解析'),
          ),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty) return;
    final Production parsed = parseScript(text);
    if (parsed.isEmpty) {
      _snack('没有识别到场次头：形如 **1　外景　地点　日**');
      return;
    }
    setState(() => _production = parsed);
    _scheduleSave();
    _snack('已导入 ${parsed.scenes.length} 场 / ${parsed.totalShots} 镜');
  }

  Future<void> _export() async {
    if (_production.isEmpty) {
      _snack('制作单是空的，先导入剧本');
      return;
    }
    final String markdown = exportMarkdown(_production);
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('镜头表'),
        content: SizedBox(
          width: 760,
          height: 460,
          child: SingleChildScrollView(
            child: SelectableText(
              markdown,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('关闭'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('复制'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: markdown));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _snack('镜头表已复制');
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_production.isEmpty ? '量潮影视云' : _production.title),
        actions: <Widget>[
          IconButton(
            tooltip: '导入剧本',
            onPressed: _import,
            icon: const Icon(Icons.upload_file),
          ),
          IconButton(
            tooltip: '导出镜头表',
            onPressed: _export,
            icon: const Icon(Icons.ios_share),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _production.isEmpty
          ? _emptyState()
          : _sceneList(),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text('还没有制作单'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _import,
            icon: const Icon(Icons.upload_file),
            label: const Text('导入剧本'),
          ),
        ],
      ),
    );
  }

  Widget _sceneList() {
    final List<Widget> rows = <Widget>[];
    int offset = 0;
    for (final Scene scene in _production.scenes) {
      rows.add(_sceneCard(scene, offset));
      offset += scene.seconds;
    }
    rows.add(
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            '共 ${_production.scenes.length} 场 / ${_production.totalShots} 镜 / '
            '${timecode(_production.totalSeconds)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ),
    );
    return ListView(children: rows);
  }

  Widget _sceneCard(Scene scene, int offset) {
    final Map<ShotStatus, int> counts = scene.statusCounts;
    final String statusText = ShotStatus.values
        .where((ShotStatus s) => (counts[s] ?? 0) > 0)
        .map((ShotStatus s) => '${s.label} ${counts[s]}')
        .join(' · ');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  '场 ${scene.number}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    scene.heading,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${timecode(offset)}–${timecode(offset + scene.seconds)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${scene.shots.length} 镜 · ${scene.seconds}″'
              '${statusText.isEmpty ? '' : ' · $statusText'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            TextFormField(
              initialValue: scene.progress,
              decoration: const InputDecoration(
                labelText: '推进句',
                hintText: '这场推进了什么；写不出来就是候选删',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (String value) {
                scene.progress = value;
                _scheduleSave();
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                const Text('读稿标记'),
                const SizedBox(width: 12),
                Expanded(
                  child: SegmentedButton<ReadMark>(
                    showSelectedIcon: false,
                    segments: ReadMark.values
                        .map(
                          (ReadMark m) => ButtonSegment<ReadMark>(
                            value: m,
                            label: Text(m.label),
                          ),
                        )
                        .toList(),
                    selected: <ReadMark>{scene.readMark},
                    onSelectionChanged: (Set<ReadMark> selected) {
                      setState(() => scene.readMark = selected.first);
                      _scheduleSave();
                    },
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => SceneScreen(
                        scene: scene,
                        startOffset: offset,
                        onChanged: _scheduleSave,
                      ),
                    ),
                  );
                  setState(() {});
                },
                icon: const Icon(Icons.view_list, size: 18),
                label: const Text('编辑镜头'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
