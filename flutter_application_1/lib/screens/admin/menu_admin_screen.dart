import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class MenuAdminScreen extends StatefulWidget {
  const MenuAdminScreen({super.key});

  @override
  State<MenuAdminScreen> createState() => _MenuAdminScreenState();
}

class _MenuAdminScreenState extends State<MenuAdminScreen> {
  bool _loading = true;
  String? _error;
  String _kind = 'all';
  String _query = '';
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final params = <String, String>{};
      if (_kind != 'all') params['kind'] = _kind;
      if (_query.trim().isNotEmpty) params['q'] = _query.trim();
      final uri = Uri.parse('${ApiConfig.baseUrl}/menu').replace(queryParameters: params);
      final res = await http.get(uri);
      if (res.statusCode != 200) {
        setState(() {
          _error = 'Сервер ответил ${res.statusCode}. Перезапусти бэкенд.';
          _loading = false;
        });
        return;
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      setState(() {
        _items = ((body['items'] ?? []) as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Нет связи с сервером';
        _loading = false;
      });
    }
  }

  Future<void> _edit({Map<String, dynamic>? existing}) async {
    final name = TextEditingController(text: existing?['name']?.toString() ?? '');
    final category = TextEditingController(text: existing?['category']?.toString() ?? '');
    final description = TextEditingController(text: existing?['description']?.toString() ?? '');
    final composition = TextEditingController(text: existing?['composition']?.toString() ?? '');
    final price = TextEditingController(text: existing?['price']?.toString() ?? '');
    final tags = TextEditingController(text: existing?['tags']?.toString() ?? '');
    var kind = existing?['kind']?.toString() ?? 'drink';
    var imageUrl = existing?['image_url']?.toString() ?? '';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Новая позиция' : 'Редактировать'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: kind,
                    decoration: const InputDecoration(labelText: 'Тип'),
                    items: const [
                      DropdownMenuItem(value: 'drink', child: Text('Напиток')),
                      DropdownMenuItem(value: 'dish', child: Text('Блюдо')),
                    ],
                    onChanged: (v) => setLocal(() => kind = v ?? kind),
                  ),
                  TextField(controller: category, decoration: const InputDecoration(labelText: 'Категория')),
                  TextField(controller: name, decoration: const InputDecoration(labelText: 'Название')),
                  TextField(controller: description, maxLines: 2, decoration: const InputDecoration(labelText: 'Описание')),
                  TextField(controller: composition, maxLines: 2, decoration: const InputDecoration(labelText: 'Состав')),
                  TextField(controller: price, decoration: const InputDecoration(labelText: 'Цена')),
                  TextField(controller: tags, decoration: const InputDecoration(labelText: 'Теги через запятую')),
                  const SizedBox(height: 12),
                  if (imageUrl.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(imageUrl.startsWith('http') ? imageUrl : '${ApiConfig.baseUrl}$imageUrl', height: 140, width: double.infinity, fit: BoxFit.cover),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1400, imageQuality: 80);
                          if (file == null) return;
                          final bytes = await file.readAsBytes();
                          final res = await http.post(
                            Uri.parse('${ApiConfig.baseUrl}/menu/upload'),
                            headers: {'Content-Type': 'application/json'},
                            body: jsonEncode({'data': base64Encode(bytes)}),
                          );
                          if (res.statusCode == 200) {
                            final url = (jsonDecode(res.body)['url'] ?? '').toString();
                            setLocal(() => imageUrl = url);
                          }
                        },
                        icon: const Icon(Icons.photo_outlined),
                        label: const Text('Фото'),
                      ),
                      const SizedBox(width: 8),
                      if (imageUrl.isNotEmpty)
                        TextButton(onPressed: () => setLocal(() => imageUrl = ''), child: const Text('Убрать')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Сохранить')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty || category.text.trim().isEmpty) return;

    final payload = {
      'kind': kind,
      'category': category.text.trim(),
      'name': name.text.trim(),
      'description': description.text.trim(),
      'composition': composition.text.trim(),
      'price': price.text.trim(),
      'tags': tags.text.trim(),
      'image_url': imageUrl,
    };
    final res = existing == null
        ? await http.post(Uri.parse('${ApiConfig.baseUrl}/menu'),
            headers: {'Content-Type': 'application/json'}, body: jsonEncode(payload))
        : await http.put(Uri.parse('${ApiConfig.baseUrl}/menu/${existing['id']}'),
            headers: {'Content-Type': 'application/json'}, body: jsonEncode(payload));
    if (!mounted) return;
    if (res.statusCode != 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не сохранилось (${res.statusCode}). Перезапусти бэкенд.')),
      );
      return;
    }
    await _load();
  }

  Future<void> _delete(int id) async {
    await http.delete(Uri.parse('${ApiConfig.baseUrl}/menu/$id'));
    await _load();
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
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Позиция'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                const Expanded(child: Text('База знаний', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
                Text('${_items.length}', style: TextStyle(color: theme.textTheme.bodySmall?.color)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) {
                _query = v;
                _load();
              },
              decoration: const InputDecoration(
                hintText: 'Поиск по названию, категории, тегам',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 8),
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
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _items.isEmpty
                        ? const Center(child: Text('Пока пусто — нажми «Позиция»'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                            itemCount: _items.length,
                            itemBuilder: (context, i) {
                              final item = _items[i];
                              final drink = item['kind'] == 'drink';
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: (item['image_url'] ?? '').toString().isNotEmpty
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            (item['image_url'].toString().startsWith('http')
                                                ? item['image_url'].toString()
                                                : '${ApiConfig.baseUrl}${item['image_url']}'),
                                            width: 48, height: 48, fit: BoxFit.cover,
                                          ),
                                        )
                                      : Icon(drink ? Icons.local_bar_outlined : Icons.restaurant_outlined, color: AppColors.accent),
                                  title: Text(item['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text('${drink ? 'Напиток' : 'Блюдо'} · ${item['category']}'
                                      '${(item['price'] ?? '').toString().isNotEmpty ? ' · ${item['price']}' : ''}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(existing: item)),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                        onPressed: () => _delete(item['id'] as int),
                                      ),
                                    ],
                                  ),
                                  onTap: () => _edit(existing: item),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
