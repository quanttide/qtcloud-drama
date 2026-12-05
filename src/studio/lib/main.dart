import 'package:flutter/material.dart';

import 'services/production_api.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const QtcloudDramaStudioApp());
}

/// 量潮影视云工作台：一部剧一张制作单——剧本进场次与镜头，逐镜填状态，导出镜头表。
class QtcloudDramaStudioApp extends StatelessWidget {
  const QtcloudDramaStudioApp({super.key, this.api});

  final ProductionApi? api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '量潮影视云',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: HomeScreen(api: api),
    );
  }
}
