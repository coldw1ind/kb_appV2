import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';

class SummaryAdminScreen extends StatefulWidget {
  const SummaryAdminScreen({super.key});

  @override
  State<SummaryAdminScreen> createState() => _SummaryAdminScreenState();
}

class _SummaryAdminScreenState extends State<SummaryAdminScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _people = [];
  List<Map<String, dynamic>> _offs = [];
  List<Map<String, dynamic>> _swaps = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final sum = await http.get(Uri.parse('${ApiConfig.baseUrl}/summary'));
      final swaps = await http.get(Uri.parse('${ApiConfig.baseUrl}/swaps'));
      final sb = jsonDecode(sum.body) as Map<String, dynamic>;
      final wb = jsonDecode(swaps.body) as Map<String, dynamic>;
      setState(() {
        _people = ((sb['people'] ?? []) as List).cast<Map<String, dynamic>>();
        _offs = ((sb['offs'] ?? []) as List).cast<Map<String, dynamic>>();
        _swaps = ((wb['swaps'] ?? []) as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _confirm(int id) async {
    await http.post(Uri.parse('${ApiConfig.baseUrl}/swaps/$id/confirm'));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) return const Center(child: CircularProgressIndicator());
    final pending = _swaps.where((s) => s['status'] == 'accepted').toList();
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Сводка', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          const Text('Обмены на подтверждение', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (pending.isEmpty) const Text('Нет') else ...pending.map((s) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${s['from_name']} → ${s['to_name']}'),
                subtitle: Text('${s['date']} · коллега согласился'),
                trailing: FilledButton(onPressed: () => _confirm(s['id'] as int), child: const Text('Подтвердить')),
              )),
          const SizedBox(height: 20),
          const Text('Часы за 30 дней', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ..._people.map((p) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(p['name'].toString()),
                subtitle: Text('${p['bar']} · ${p['role']}'),
                trailing: Text('${p['hours']} ч · ${p['shifts']} смен'),
              )),
          const SizedBox(height: 20),
          const Text('Чаще берут выходные', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_offs.isEmpty) const Text('Пока нет данных') else ..._offs.map((o) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(o['name'].toString()),
                trailing: Text('${o['offs']}'),
              )),
        ],
      ),
    );
  }
}
