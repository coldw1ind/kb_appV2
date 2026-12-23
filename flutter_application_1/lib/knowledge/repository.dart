import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../api/api_config.dart';
import '../api/auth_state.dart';

typedef RowData = Map<String, dynamic>;
const materials = {'article', 'guide', 'policy', 'document'};
const tracked = {'activity', 'deal', 'task', 'project'};
const labels = {
  'activity': 'Дело',
  'article': 'Статья',
  'guide': 'Инструкция',
  'policy': 'Регламент',
  'document': 'Документ',
  'deal': 'Сделка',
  'contact': 'Контакт',
  'task': 'Задача',
  'project': 'Проект',
  'message': 'Сообщение',
  'time': 'Запись времени',
  'site': 'Сайт',
};
const stages = {
  'planned': 'Запланировано',
  'active': 'В работе',
  'done': 'Завершено',
};
const linkFields = ['project_id', 'material_id', 'contact_id', 'deal_id'];
const managerRoles = {'Менеджер', 'Управляющий', 'Суперпользователь'};

class ServiceError implements Exception {
  final String text;
  ServiceError(this.text);
  @override
  String toString() => text;
}

class KnowledgeStore extends ChangeNotifier {
  final bool mobile;
  KnowledgeStore({this.mobile = false, http.Client? client})
    : client = client ?? http.Client();
  final http.Client client;
  final _token = AuthState.kbToken;
  int me = 0;
  bool admin = false, ready = false, expired = false, _disposed = false;
  String? error;
  int _sequence = 0;
  List<RowData> entries = [], people = [], comments = [], alerts = [];
  Map<int, RowData> byId = {}, staff = {};
  List<RowData> get live =>
      entries.where((r) => r['archived'] != true).toList();
  Iterable<RowData> get unread => alerts.where((r) => r['seen'] != true);
  String name(int? id) => staff[id]?['username'] ?? 'Сотрудник';
  List<RowData> kind(String k) => live.where((r) => r['kind'] == k).toList();
  List<RowData> matches(String text) {
    final words = text.toLowerCase().trim().split(RegExp(r'\s+'));
    if (text.trim().isEmpty) return live;
    return live.where((r) {
      final values = [
        r['title'],
        r['body'],
        r['email'],
        r['phone'],
        r['file_name'],
        labels[r['kind']],
        name(r['owner_id']),
        for (final f in linkFields) byId[r[f]]?['title'],
      ].whereType<String>().join(' ').toLowerCase();
      return words.every(values.contains);
    }).toList();
  }

  Future<http.Response> _request(
    String path,
    String method, [
    RowData? data,
  ]) async {
    try {
      final req = http.Request(
        method,
        Uri.parse('${ApiConfig.baseUrl}/kb/$path'),
      );
      req.headers['Authorization'] = 'Bearer $_token';
      if (data != null) {
        req.headers['Content-Type'] = 'application/json; charset=utf-8';
        req.body = jsonEncode(data);
      }
      final res = await client
          .send(req)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));
      if (res.statusCode >= 400) {
        if (res.statusCode == 401) expired = true;
        Object? detail;
        try {
          detail = jsonDecode(utf8.decode(res.bodyBytes))['detail'];
        } catch (_) {}
        throw ServiceError(
          detail is String
              ? detail
              : res.statusCode == 422
              ? 'Проверьте заполнение полей'
              : 'Не удалось выполнить запрос (${res.statusCode})',
        );
      }
      return res;
    } on ServiceError {
      rethrow;
    } catch (_) {
      throw ServiceError('Нет связи с сервером. Проверьте подключение.');
    }
  }

  void apply(RowData data) {
    List<RowData> rows(String key) => (data[key] as List).cast<RowData>();
    me = data['me'];
    admin = data['admin'];
    entries = rows('entries');
    people = rows('people');
    alerts = rows('alerts');
    comments = rows('comments');
    staff = {for (final p in people) p['id']: p};
    byId = {for (final r in entries) r['id']: r};
    ready = true;
    error = null;
  }

  Future<void> refresh() async {
    final seq = ++_sequence;
    try {
      final r = await _request(
        mobile ? 'workspace?mobile=true' : 'workspace',
        'GET',
      );
      if (seq == _sequence && !_disposed) {
        apply(jsonDecode(utf8.decode(r.bodyBytes)));
      }
    } catch (e) {
      if (seq == _sequence) error = e.toString();
    }
    if (!_disposed && seq == _sequence) notifyListeners();
  }

  Future<void> change(
    String path, {
    RowData? data,
    String method = 'POST',
  }) async {
    await _request(path, method, data);
    await refresh();
  }

  Future<Uint8List> file(int id) async =>
      (await _request('entries/$id/file', 'GET')).bodyBytes;
  Future<void> mark([int? id]) async {
    if (unread.any((a) => id == null || a['entry_id'] == id)) {
      await change(id == null ? 'seen' : 'seen?entry_id=$id');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    client.close();
    super.dispose();
  }
}
