import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class NewsAdminScreen extends StatefulWidget {
  const NewsAdminScreen({super.key});

  @override
  State<NewsAdminScreen> createState() => _NewsAdminScreenState();
}

class _NewsAdminScreenState extends State<NewsAdminScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _posts = [];
  final _title = TextEditingController();
  final _body = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/news'));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      setState(() {
        _posts = ((body['posts'] ?? []) as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _publish() async {
    final title = _title.text.trim();
    final text = _body.text.trim();
    if (title.isEmpty || text.isEmpty) return;
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/news'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'title': title, 'body': text, 'author': 'Админ'}),
    );
    if (res.statusCode == 200) {
      _title.clear();
      _body.clear();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Пост опубликован')));
      }
    }
  }

  Future<void> _delete(int id) async {
    await http.delete(Uri.parse('${ApiConfig.baseUrl}/news/$id'));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const Text('Новости', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Пост увидят все сотрудники на главной',
                    style: TextStyle(color: theme.textTheme.bodySmall?.color)),
                const SizedBox(height: 16),
                TextField(controller: _title, decoration: const InputDecoration(labelText: 'Заголовок')),
                const SizedBox(height: 10),
                TextField(
                  controller: _body,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(labelText: 'Текст поста'),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: _publish,
                    icon: const Icon(Icons.send),
                    label: const Text('Опубликовать'),
                  ),
                ),
                const SizedBox(height: 20),
                if (_posts.isEmpty)
                  const Text('Постов пока нет')
                else
                  ..._posts.map((p) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(p['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(p['body'].toString(), maxLines: 3, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.error),
                            onPressed: () => _delete(p['id'] as int),
                          ),
                        ),
                      )),
              ],
            ),
    );
  }
}
