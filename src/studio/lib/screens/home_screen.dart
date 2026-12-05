import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/production.dart';
import '../services/exporter.dart';
import '../services/production_api.dart';
import '../services/script_parser.dart';
import 'scene_screen.dart';

/// 制作单总览：片单、场次清点、镜头编辑与导出。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.api});

  final ProductionApi? api;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ProductionApi _api = widget.api ?? ProductionApi();
  Production _production = Production();
  String? _productionId;
  List<ProductionSummary> _summaries = <ProductionSummary>[];
  Timer? _saveTimer;
  bool _loaded = false;
  String? _error;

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
    setState(() => _error = null);
    try {
      final List<ProductionSummary> list = await _api.list();
      Production? opened;
      String? openedId;
      if (list.isNotEmpty) {
        opened = await _api.fetch(list.first.id);
        if (opened != null) openedId = list.first.id;
      }
      if (!mounted) return;
      setState(() {
        _summaries = list;
        _production = opened ?? Production();
        _productionId = openedId;
        _loaded = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loaded = true;
      });
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _save);
  }

  Future<void> _save() async {
    final String? id = _productionId;
    if (id == null) return;
    try {
      await _api.put(id, _production);
      final List<ProductionSummary> list = await _api.list();
      if (!mounted) return;
      setState(() => _summaries = list);
    } catch (error) {
      if (!mounted) return;
      _snack('保存失败：$error');
    }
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
    final String id = 'p${DateTime.now().millisecondsSinceEpoch}';
    _saveTimer?.cancel();
    try {
      await _api.put(id, parsed);
      final List<ProductionSummary> list = await _api.list();
      if (!mounted) return;
      setState(() {
        _summaries = list;
        _production = parsed;
        _productionId = id;
      });
      _snack('已导入 ${parsed.scenes.length} 场 / ${parsed.totalShots} 镜');
    } catch (error) {
      if (!mounted) return;
      _snack('导入失败：$error');
    }
  }

  Future<void> _openSheet() async {
    List<ProductionSummary> list = _summaries;
    try {
      list = await _api.list();
    } catch (_) {
      // 列表拉不到就用已有缓存。
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setSheetState) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  '片单',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('还没有制作单'),
                ),
              for (final ProductionSummary summary in list)
                ListTile(
                  leading: Icon(
                    summary.id == _productionId
                        ? Icons.radio_button_checked
                        : Icons.movie_outlined,
                  ),
                  title: Text(summary.title),
                  subtitle: Text(
                    '${summary.scenes} 场 · ${summary.shots} 镜 · '
                    '${timecode(summary.seconds)}',
                  ),
                  trailing: IconButton(
                    tooltip: '删除',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _delete(summary.id);
                    },
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _open(summary.id);
                  },
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(String id) async {
    try {
      final Production? production = await _api.fetch(id);
      if (production == null) {
        _snack('制作单已不存在');
        return;
      }
      if (!mounted) return;
      setState(() {
        _production = production;
        _productionId = id;
      });
    } catch (error) {
      if (!mounted) return;
      _snack('打开失败：$error');
    }
  }

  Future<void> _delete(String id) async {
    try {
      await _api.delete(id);
      final List<ProductionSummary> list = await _api.list();
      if (!mounted) return;
      setState(() {
        _summaries = list;
        if (_productionId == id) {
          _production = Production();
          _productionId = null;
        }
      });
    } catch (error) {
      if (!mounted) return;
      _snack('删除失败：$error');
    }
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
            tooltip: '片单',
            onPressed: _loaded && _error == null ? _openSheet : null,
            icon: const Icon(Icons.video_library_outlined),
          ),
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
          : _error != null
          ? _errorState()
          : _production.isEmpty
          ? _emptyState()
          : _sceneList(),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('连不上 provider'),
            const SizedBox(height: 8),
            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                setState(() => _loaded = false);
                _load();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('重试'),
            ),
          ],
        ),
      ),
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
              key: ValueKey<Scene>(scene),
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
