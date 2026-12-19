import 'dart:convert';
import 'package:image_picker/image_picker.dart';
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
  final _pollQuestion = TextEditingController();
  final List<TextEditingController> _pollOptions = [
    TextEditingController(),
    TextEditingController(),
  ];
  bool _hasPoll = false;
  String _imageUrl = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _pollQuestion.dispose();
    for (final c in _pollOptions) {
      c.dispose();
    }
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

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      imageQuality: 80,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/menu/upload'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'data': base64Encode(bytes)}),
    );
    if (res.statusCode == 200) {
      final url = (jsonDecode(res.body)['url'] ?? '').toString();
      if (mounted) setState(() => _imageUrl = url);
    }
  }

  Future<void> _publish() async {
    final title = _title.text.trim();
    final text = _body.text.trim();
    if (title.isEmpty || text.isEmpty) return;

    String? pollQ;
    String? pollOpts;
    if (_hasPoll) {
      final q = _pollQuestion.text.trim();
      final opts = _pollOptions
          .map((c) => c.text.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (q.isNotEmpty) {
        pollQ = q;
        pollOpts = opts.isEmpty ? 'Да|Нет' : opts.join('|');
      }
    }

    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/news'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'title': title,
        'body': text,
        'author': 'Админ',
        if (_imageUrl.isNotEmpty) 'image_url': _imageUrl,
        'poll_question': ?pollQ,
        'poll_options': ?pollOpts,
      }),
    );
    if (res.statusCode == 200) {
      _title.clear();
      _body.clear();
      _pollQuestion.clear();
      for (final c in _pollOptions) {
        c.clear();
      }
      setState(() {
        _hasPoll = false;
        _imageUrl = '';
      });
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Пост опубликован')),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка публикации: ${res.statusCode}')),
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

                const SizedBox(height: 14),

                // Плитка загрузки картинки
                GestureDetector(
                  onTap: _imageUrl.isEmpty ? _pickImage : null,
                  child: Container(
                    width: double.infinity,
                    height: _imageUrl.isEmpty ? 110 : 180,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.line, width: 1.2),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _imageUrl.isEmpty
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: AppColors.accent,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Добавить картинку',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                _imageUrl.startsWith('http')
                                    ? _imageUrl
                                    : '${ApiConfig.baseUrl}$_imageUrl',
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: AppColors.textHint,
                                    size: 36,
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.55),
                                      ],
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      _PhotoAction(
                                        icon: Icons.swap_horiz_rounded,
                                        tooltip: 'Заменить',
                                        onTap: _pickImage,
                                      ),
                                      const SizedBox(width: 8),
                                      _PhotoAction(
                                        icon: Icons.delete_outline_rounded,
                                        tooltip: 'Убрать',
                                        onTap: () => setState(() => _imageUrl = ''),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text('Добавить опрос', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Switch(
                      value: _hasPoll,
                      onChanged: (v) => setState(() => _hasPoll = v),
                    ),
                  ],
                ),
                if (_hasPoll) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _pollQuestion,
                    style: fieldTextStyle,
                    decoration: deco('Вопрос опроса'),
                  ),
                  const SizedBox(height: 8),
                  ..._pollOptions.asMap().entries.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: e.value,
                                style: fieldTextStyle,
                                decoration: deco('Вариант ${e.key + 1}'),
                              ),
                            ),
                            if (_pollOptions.length > 2)
                              IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () {
                                  setState(() {
                                    e.value.dispose();
                                    _pollOptions.removeAt(e.key);
                                  });
                                },
                              ),
                          ],
                        ),
                      )),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _pollOptions.add(TextEditingController())),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Ещё вариант'),
                    ),
                  ),
                ],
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
                          imageUrl: (p['image_url'] ?? '').toString(),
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
  final String imageUrl;
  final VoidCallback onDelete;

  const _NewsPostCard({
    required this.title,
    required this.body,
    required this.author,
    required this.createdAt,
    required this.imageUrl,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl.isNotEmpty;
    final fullUrl = hasImage
        ? (imageUrl.startsWith('http') ? imageUrl : '${ApiConfig.baseUrl}$imageUrl')
        : '';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImage)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: Image.network(
                fullUrl,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 160,
                  color: AppColors.background,
                  child: const Center(
                    child: Icon(Icons.broken_image_outlined, color: AppColors.textHint),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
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
          ),
        ],
      ),
    );
  }
}

class _PhotoAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _PhotoAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
        ),
      ),
    );
  }
}