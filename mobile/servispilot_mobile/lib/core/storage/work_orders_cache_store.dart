import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_detail.dart';
import 'package:servispilot_mobile/features/work_orders/models/work_order_summary.dart';

typedef CacheScopeProvider = String? Function();

class WorkOrdersCacheStore {
  WorkOrdersCacheStore(this._scopeProvider);

  final CacheScopeProvider _scopeProvider;

  Future<void> writeList(List<WorkOrderSummary> items) async {
    final key = _buildKey('list');
    if (key == null) {
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    final payload = items.map((item) => item.toJson()).toList();
    await preferences.setString(key, jsonEncode(payload));
  }

  Future<List<WorkOrderSummary>> readList() async {
    final key = _buildKey('list');
    if (key == null) {
      return const [];
    }

    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(key);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => WorkOrderSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> writeDetail(WorkOrderDetail detail) async {
    final key = _buildKey('detail.${detail.id}');
    if (key == null) {
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(key, jsonEncode(detail.toJson()));
  }

  Future<WorkOrderDetail?> readDetail(String id) async {
    final key = _buildKey('detail.$id');
    if (key == null) {
      return null;
    }

    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(key);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return WorkOrderDetail.fromJson(decoded);
  }

  Future<void> removeDetail(String id) async {
    final key = _buildKey('detail.$id');
    if (key == null) {
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(key);
  }

  String? _buildKey(String suffix) {
    final scope = _scopeProvider();
    if (scope == null || scope.isEmpty) {
      return null;
    }

    return 'servispilot.work_orders.${Uri.encodeComponent(scope)}.$suffix';
  }
}
