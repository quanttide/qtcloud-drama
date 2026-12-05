import 'package:flutter/material.dart';

import '../models/production.dart';

const List<String> framings = <String>[
  '远景',
  '全景',
  '中景',
  '中近',
  '近景',
  '特写',
  '大特写',
  '空镜',
];

/// 一场里的镜头清单：逐镜改景别、秒数、画面、台词、资产与状态。
class SceneScreen extends StatefulWidget {
  const SceneScreen({
    super.key,
    required this.scene,
    required this.startOffset,
    required this.onChanged,
  });

  final Scene scene;
  final int startOffset;
  final VoidCallback onChanged;

  @override
  State<SceneScreen> createState() => _SceneScreenState();
}

class _SceneScreenState extends State<SceneScreen> {
  void _touch() {
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final Scene scene = widget.scene;
    int offset = widget.startOffset;
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < scene.shots.length; i++) {
      rows.add(_shotCard(scene.shots[i], i, offset));
      offset += scene.shots[i].seconds;
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('场 ${scene.number} · ${scene.shots.length} 镜'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          scene.shots.add(Shot(framing: '中景', seconds: 8, action: ''));
          _touch();
        },
        icon: const Icon(Icons.add),
        label: const Text('加一镜'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: rows,
      ),
    );
  }

  Widget _shotCard(Shot shot, int index, int offset) {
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
                  '镜 ${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                Text(
                  '${timecode(offset)}–${timecode(offset + shot.seconds)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                IconButton(
                  tooltip: '删除这一镜',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    widget.scene.shots.removeAt(index);
                    _touch();
                  },
                ),
              ],
            ),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: shot.framing,
                    decoration: const InputDecoration(
                      labelText: '景别',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: framings
                        .map(
                          (String f) => DropdownMenuItem<String>(
                            value: f,
                            child: Text(f),
                          ),
                        )
                        .toList(),
                    onChanged: (String? value) {
                      if (value == null) return;
                      shot.framing = value;
                      _touch();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    initialValue: shot.seconds.toString(),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '秒',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (String value) {
                      final int? parsed = int.tryParse(value.trim());
                      if (parsed == null || parsed <= 0) return;
                      shot.seconds = parsed;
                      widget.onChanged();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: shot.action,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: '画面',
                hintText: '写看得见的动作',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (String value) {
                shot.action = value;
                widget.onChanged();
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: shot.dialogue,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: '台词／字幕',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (String value) {
                shot.dialogue = value;
                widget.onChanged();
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: shot.asset,
              decoration: const InputDecoration(
                labelText: '资产引用',
                hintText: '概念图、参考视频或外部产物',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (String value) {
                shot.asset = value;
                widget.onChanged();
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: ShotStatus.values
                  .map(
                    (ShotStatus status) => ChoiceChip(
                      label: Text(status.label),
                      selected: shot.status == status,
                      onSelected: (_) {
                        shot.status = status;
                        _touch();
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
