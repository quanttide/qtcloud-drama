import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/production.dart';

/// 制作单接口：剧本与场次镜头都存在 provider，studio 直接读写。
class ProductionApi {
  ProductionApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl =
          baseUrl ??
          const String.fromEnvironment(
            'PROVIDER_BASE',
            defaultValue: 'https://api.quanttide.com/qtcloud-drama',
          );

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<List<ProductionSummary>> list() async {
    final http.Response response = await _client.get(_uri('/productions'));
    _ensure(response, '读取片单');
    final Map<String, dynamic> json =
        jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> rows =
        json['productions'] as List<dynamic>? ?? <dynamic>[];
    return rows
        .map(
          (dynamic e) => ProductionSummary.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }

  Future<Production?> fetch(String id) async {
    final http.Response response = await _client.get(
      _uri('/productions/$id'),
    );
    if (response.statusCode == 404) return null;
    _ensure(response, '读取制作单');
    return Production.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> put(String id, Production production) async {
    final http.Response response = await _client.put(
      _uri('/productions/$id'),
      headers: const <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(production.toJson()),
    );
    _ensure(response, '保存制作单');
  }

  Future<void> delete(String id) async {
    final http.Response response = await _client.delete(
      _uri('/productions/$id'),
    );
    if (response.statusCode == 404) return;
    _ensure(response, '删除制作单');
  }

  void _ensure(http.Response response, String action) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw ProductionApiException(
      '$action失败（${response.statusCode}）：${response.body}',
    );
  }
}

/// 接口调用失败。
class ProductionApiException implements Exception {
  ProductionApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
