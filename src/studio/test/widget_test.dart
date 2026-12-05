import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_drama_studio/main.dart';
import 'package:qtcloud_drama_studio/models/production.dart';
import 'package:qtcloud_drama_studio/services/production_api.dart';

class _EmptyApi extends ProductionApi {
  _EmptyApi() : super(baseUrl: 'http://fake');

  @override
  Future<List<ProductionSummary>> list() async => <ProductionSummary>[];
}

class _DownApi extends ProductionApi {
  _DownApi() : super(baseUrl: 'http://fake');

  @override
  Future<List<ProductionSummary>> list() async =>
      throw ProductionApiException('Connection refused');
}

void main() {
  testWidgets('片单为空时展示导入入口', (WidgetTester tester) async {
    await tester.pumpWidget(QtcloudDramaStudioApp(api: _EmptyApi()));
    await tester.pumpAndSettle();

    expect(find.text('量潮影视云'), findsOneWidget);
    expect(find.text('还没有制作单'), findsOneWidget);
  });

  testWidgets('provider 不可达时给出重试', (WidgetTester tester) async {
    await tester.pumpWidget(QtcloudDramaStudioApp(api: _DownApi()));
    await tester.pumpAndSettle();

    expect(find.text('连不上 provider'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });
}
