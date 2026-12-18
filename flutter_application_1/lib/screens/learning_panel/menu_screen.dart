import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  bool _loading = true;
  String _kind = 'all';
  String _query = '';
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/menu').replace(queryParameters: {
        if (_kind != 'all') 'kind': _kind,
        if (_query.trim().isNotEmpty) 'q': _query.trim(),
      });
      final res = await http.get(uri);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      setState(() {
        _items = ((body['items'] ?? []) as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }


  Widget _chip(String value, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _kind == value,
        onSelected: (_) {
          setState(() => _kind = value);
          _load();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final item in _items) {
      final key = '${item['kind']}|${item['category']}';
      groups.putIfAbsent(key, () => []).add(item);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Меню', style: TextStyle(fontFamily: "Roboto")),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) {
                _query = v;
                _load();
              },
              decoration: const InputDecoration(
                hintText: 'Найти блюдо или напиток',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _chip('all', 'Все'),
                _chip('drink', 'Напитки'),
                _chip('dish', 'Блюда'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : groups.isEmpty
                    ? const Center(child: Text('Пока пусто', style: TextStyle(color: AppColors.textMuted)))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: groups.entries.map((e) {
                          final kind = e.key.split('|').first;
                          final category = e.key.split('|').last;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                                child: Text(
                                  '${kind == 'drink' ? 'Напитки' : 'Блюда'} · $category',
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted),
                                ),
                              ),
                              ...e.value.map((item) => _card(item)),
                            ],
                          );
                        }).toList(),
                      ),
          ),
        ],
      ),
    );
  }


  Widget _thumb(Map<String, dynamic> item) {
    final raw = (item['image_url'] ?? '').toString();
    if (raw.isEmpty) {
      return Icon(item['kind'] == 'drink' ? Icons.local_bar_outlined : Icons.restaurant_outlined, color: AppColors.accent);
    }
    final url = raw.startsWith('http') ? raw : '${ApiConfig.baseUrl}$raw';
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(url, width: 56, height: 56, fit: BoxFit.cover),
    );
  }

  Widget _card(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(item),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _thumb(item),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      if ((item['description'] ?? '').toString().isNotEmpty)
                        Text(item['description'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
                if ((item['price'] ?? '').toString().isNotEmpty)
                  Text(item['price'].toString(), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accent)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ((item['image_url'] ?? '').toString().isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  item['image_url'].toString().startsWith('http')
                      ? item['image_url'].toString()
                      : '${ApiConfig.baseUrl}${item['image_url']}',
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(item['name'].toString(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, fontFamily: "Roboto")),
            const SizedBox(height: 4),
            Text('${item['kind'] == 'drink' ? 'Напиток' : 'Блюдо'} · ${item['category']}',
                style: const TextStyle(color: AppColors.textMuted)),
            if ((item['price'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item['price'].toString(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.accent)),
            ],
            if ((item['description'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(item['description'].toString(), style: const TextStyle(height: 1.4)),
            ],
            if ((item['composition'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('Состав', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(item['composition'].toString(), style: const TextStyle(height: 1.4)),
            ],
            if ((item['tags'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                children: item['tags'].toString().split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).map((t) {
                  return Chip(label: Text(t), visualDensity: VisualDensity.compact);
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
