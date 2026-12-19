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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Пост опубликован')),
        );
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

    const fieldTextStyle = TextStyle(
      color: Color(0xFFD6D3E3),
      fontSize: 15,
      fontWeight: FontWeight.w500,
    );
    const labelStyle = TextStyle(
      color: Color(0xFF9C98B3),
      fontSize: 13,
      fontWeight: FontWeight.w500,
    );
    const hintStyle = TextStyle(
      color: Color(0xFF8A86A0),
      fontSize: 14,
    );

    InputDecoration deco(String label) => InputDecoration(
          labelText: label,
          labelStyle: labelStyle,
          floatingLabelStyle: labelStyle,
          hintStyle: hintStyle,
          isDense: true,
          filled: true,
          fillColor: AppColors.background,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
          ),
        );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                // Заголовок
                const Text(
                  'Новости',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Пост увидят все сотрудники на главной',
                  style: TextStyle(
                    color: theme.textTheme.bodySmall?.color,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),

                // Форма создания поста
                TextField(
                  controller: _title,
                  style: fieldTextStyle,
                  decoration: deco('Заголовок'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _body,
                  style: fieldTextStyle,
                  minLines: 3,
                  maxLines: 6,
                  decoration: deco('Текст поста'),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: _publish,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.background,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text(
                        'Опубликовать',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Список постов
                if (_posts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: Center(
                      child: Text(
                        'Постов пока нет',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  )
                else
                  ..._posts.map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _NewsPostCard(
                          title: p['title'].toString(),
                          body: p['body'].toString(),
                          author: (p['author'] ?? '').toString(),
                          createdAt: (p['created_at'] ?? p['date'] ?? '').toString(),
                          onDelete: () => _delete(p['id'] as int),
                        ),
                      )),
              ],
            ),
    );
  }
}

class _NewsPostCard extends StatelessWidget {
  final String title;
  final String body;
  final String author;
  final String createdAt;
  final VoidCallback onDelete;

  const _NewsPostCard({
    required this.title,
    required this.body,
    required this.author,
    required this.createdAt,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
                if (author.isNotEmpty || createdAt.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (author.isNotEmpty)
                        Text(
                          author,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (author.isNotEmpty && createdAt.isNotEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text('·', style: TextStyle(color: AppColors.textHint)),
                        ),
                      if (createdAt.isNotEmpty)
                        Text(
                          createdAt,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          // Круглая кнопка удаления
          Material(
            color: AppColors.error.withValues(alpha: 0.12),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onDelete,
              child: const Padding(
                padding: EdgeInsets.all(9),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                  size: 19,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}