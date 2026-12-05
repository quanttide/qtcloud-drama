import 'package:flutter/material.dart';

void main() {
  runApp(const QtcloudDramaStudioApp());
}

class QtcloudDramaStudioApp extends StatelessWidget {
  const QtcloudDramaStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '量潮影视云',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('量潮影视云')),
        body: const Center(child: Text('工作台内容待上架')),
      ),
    );
  }
}
