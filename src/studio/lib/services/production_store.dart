import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/production.dart';

/// 制作单本地存储：单机一份，整张单存 JSON。
class ProductionStore {
  static const String _key = 'qtcloud_drama_production';

  Future<Production?> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Production.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  Future<void> save(Production production) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(production.toJson()));
  }
}
