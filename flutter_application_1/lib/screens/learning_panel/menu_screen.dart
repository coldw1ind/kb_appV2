import '../../widgets/menu_price.dart';
import 'dart:convert';
import 'dart:ui';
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
      child: Image.network(url, width: 56, height: 56, fit: BoxFit.contain),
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
                  Text(menuPrice(item['price']), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accent)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(Map<String, dynamic> item) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => _MenuDetailDialog(item: item),
    );
  }
}

class _MenuDetailDialog extends StatelessWidget {
  final Map<String, dynamic> item;

  const _MenuDetailDialog({required this.item});

  String get _imageUrl {
    final raw = (item['image_url'] ?? '').toString();
    if (raw.isEmpty) return '';
    return raw.startsWith('http') ? raw : '${ApiConfig.baseUrl}$raw';
  }

  @override
  Widget build(BuildContext context) {
    final name = item['name'].toString();
    final kindLabel = item['kind'] == 'drink' ? 'Напиток' : 'Блюдо';
    final category = (item['category'] ?? '').toString();
    final price = menuPrice(item['price']);
    final description = (item['description'] ?? '').toString();
    final composition = (item['composition'] ?? '').toString();
    final tags = (item['tags'] ?? '').toString();
    final url = _imageUrl;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ← ИЗМЕНЕНО: картинка с размытой подложкой, без полос
              if (url.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 240,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Размытая копия на весь блок
                        Image.network(
                          url,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                        BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.25),
                          ),
                        ),
                        // Сама картинка целиком по центру
                        Center(
                          child: Image.network(
                            url,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.textHint,
                              size: 40,
                            ),
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return const CircularProgressIndicator(
                                color: AppColors.accent,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              Text(
                name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  fontFamily: "Roboto",
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),

              Text(
                '$kindLabel${category.isNotEmpty ? ' · $category' : ''}',
                style: const TextStyle(color: AppColors.textMuted),
              ),

              if (price.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
              ],

              if (description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(description, style: const TextStyle(height: 1.4)),
              ],

              if (composition.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'Состав',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(composition, style: const TextStyle(height: 1.4)),
              ],

              if (tags.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags
                      .split(',')
                      .map((t) => t.trim())
                      .where((t) => t.isNotEmpty)
                      .map((t) => Chip(
                            label: Text(t),
                            visualDensity: VisualDensity.compact,
                          ))
                      .toList(),
                ),
              ],

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text('Закрыть'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}