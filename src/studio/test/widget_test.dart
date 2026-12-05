import 'package:flutter_test/flutter_test.dart';

import 'package:qtcloud_drama_studio/main.dart';

void main() {
  testWidgets('应用壳渲染标题与占位说明', (WidgetTester tester) async {
    await tester.pumpWidget(const QtcloudDramaStudioApp());

    expect(find.text('量潮影视云'), findsOneWidget);
    expect(find.text('工作台内容待上架'), findsOneWidget);
  });
}
