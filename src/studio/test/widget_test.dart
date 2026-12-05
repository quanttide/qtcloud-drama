import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_drama_studio/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('空库时展示导入入口', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const QtcloudDramaStudioApp());
    await tester.pumpAndSettle();

    expect(find.text('量潮影视云'), findsOneWidget);
    expect(find.text('还没有制作单'), findsOneWidget);
    expect(find.text('导入剧本'), findsOneWidget);
  });
}
