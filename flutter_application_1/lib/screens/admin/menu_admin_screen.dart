import '../../widgets/menu_price.dart';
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
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/menu',
      ).replace(queryParameters: params);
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
    final name = TextEditingController(
      text: existing?['name']?.toString() ?? '',
    );
    final category = TextEditingController(
      text: existing?['category']?.toString() ?? '',
    );
    final description = TextEditingController(
      text: existing?['description']?.toString() ?? '',
    );
    final composition = TextEditingController(
      text: existing?['composition']?.toString() ?? '',
    );
    final price = TextEditingController(
      text: existing?['price']?.toString().replaceAll('₽', '').trim() ?? '',
    );
    final tags = TextEditingController(
      text: existing?['tags']?.toString() ?? '',
    );
    var kind = existing?['kind']?.toString() ?? 'drink';
    var imageUrl = existing?['image_url']?.toString() ?? '';

    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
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
          const hintStyle = TextStyle(color: Color(0xFF8A86A0), fontSize: 14);

          InputDecoration deco(String label) => InputDecoration(
            labelText: label,
            labelStyle: labelStyle,
            floatingLabelStyle: labelStyle,
            hintStyle: hintStyle,
            isDense: true,
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.accent, width: 1.5),
            ),
          );

          Future<void> pickPhoto() async {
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
              setLocal(() => imageUrl = url);
            }
          }

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 28,
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 560),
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
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            existing == null
                                ? Icons.add_rounded
                                : Icons.edit_outlined,
                            color: AppColors.accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            existing == null
                                ? 'Новая позиция'
                                : 'Редактировать',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textMuted,
                          ),
                          tooltip: 'Закрыть',
                        ),
                        const SizedBox(width: 4),
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: const CircleBorder(),
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.background,
                              elevation: 0,
                            ),
                            child: const Icon(Icons.check_rounded, size: 22),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: kind,
                            dropdownColor: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            menuMaxHeight: 240,
                            icon: const Icon(
                              Icons.expand_more_rounded,
                              color: AppColors.textMuted,
                            ),
                            style: fieldTextStyle,
                            decoration: deco('Тип'),
                            items: const [
                              DropdownMenuItem(
                                value: 'drink',
                                child: Text('Напиток'),
                              ),
                              DropdownMenuItem(
                                value: 'dish',
                                child: Text('Блюдо'),
                              ),
                            ],
                            onChanged: (v) => setLocal(() {
                              if (v != null && kind != v) {
                                kind = v;
                                category.clear();
                              }
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: category.text.isEmpty
                                ? null
                                : category.text,
                            style: fieldTextStyle,
                            decoration: deco('Категория'),
                            items:
                                {
                                      if (category.text.isNotEmpty)
                                        category.text,
                                      ...(kind == 'drink'
                                          ? [
                                              'Коктейль',
                                              'Сет',
                                              'Пиво',
                                              'Вино',
                                              'Крепкий алкоголь',
                                              'Шот',
                                              'Лимонад',
                                              'Чай',
                                              'Кофе',
                                              'Безалкогольное',
                                            ]
                                          : [
                                              'Сковородка',
                                              'Суп',
                                              'Салат',
                                              'Закуска',
                                              'Сет',
                                              'Бургер',
                                              'Горячее',
                                              'Десерт',
                                            ]),
                                      'Другое',
                                    }
                                    .map(
                                      (x) => DropdownMenuItem(
                                        value: x,
                                        child: Text(x),
                                      ),
                                    )
                                    .toList(),
                            key: ValueKey(kind),
                            onChanged: (v) => category.text = v ?? '',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: name,
                            style: fieldTextStyle,
                            decoration: deco('Название'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: price,
                            style: fieldTextStyle,
                            keyboardType: TextInputType.number,
                            decoration: deco('Цена').copyWith(suffixText: '₽'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: description,
                      maxLines: 2,
                      style: fieldTextStyle,
                      decoration: deco('Описание'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: composition,
                      maxLines: 2,
                      style: fieldTextStyle,
                      decoration: deco('Состав'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: tags,
                      style: fieldTextStyle,
                      decoration: deco('Теги через запятую'),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: imageUrl.isEmpty ? pickPhoto : null,
                      child: Container(
                        width: double.infinity,
                        height: imageUrl.isEmpty ? 120 : 180,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.line, width: 1.2),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: imageUrl.isEmpty
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: AppColors.accent.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.add_photo_alternate_outlined,
                                      color: AppColors.accent,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Добавить фото',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              )
                            : Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(
                                    imageUrl.startsWith('http')
                                        ? imageUrl
                                        : '${ApiConfig.baseUrl}$imageUrl',
                                    fit: BoxFit.contain,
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
                                            Colors.black.withValues(
                                              alpha: 0.55,
                                            ),
                                          ],
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          _PhotoAction(
                                            icon: Icons.swap_horiz_rounded,
                                            tooltip: 'Заменить',
                                            onTap: pickPhoto,
                                          ),
                                          const SizedBox(width: 8),
                                          _PhotoAction(
                                            icon: Icons.delete_outline_rounded,
                                            tooltip: 'Убрать',
                                            onTap: () =>
                                                setLocal(() => imageUrl = ''),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (ok != true || name.text.trim().isEmpty || category.text.trim().isEmpty) {
      return;
    }

    final payload = {
      'kind': kind,
      'category': category.text.trim(),
      'name': name.text.trim(),
      'description': description.text.trim(),
      'composition': composition.text.trim(),
      'price': price.text.replaceAll('₽', '').trim(),
      'tags': tags.text.trim(),
      'image_url': imageUrl,
    };
    final res = existing == null
        ? await http.post(
            Uri.parse('${ApiConfig.baseUrl}/menu'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
        : await http.put(
            Uri.parse('${ApiConfig.baseUrl}/menu/${existing['id']}'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          );
    if (!mounted) return;
    if (res.statusCode != 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Не сохранилось (${res.statusCode}). Перезапусти бэкенд.',
          ),
        ),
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

  String _imgUrl(Map<String, dynamic> item) {
    final raw = (item['image_url'] ?? '').toString();
    if (raw.isEmpty) return '';
    return raw.startsWith('http') ? raw : '${ApiConfig.baseUrl}$raw';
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
                const Expanded(
                  child: Text(
                    'База знаний',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '${_items.length}',
                  style: TextStyle(color: theme.textTheme.bodySmall?.color),
                ),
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
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final crossAxisCount = width >= 1100
                          ? 4
                          : width >= 760
                          ? 3
                          : 2;

                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.82,
                        ),
                        itemCount: _items.length,
                        itemBuilder: (context, i) {
                          final item = _items[i];
                          final drink = item['kind'] == 'drink';
                          final url = _imgUrl(item);
                          final price = menuPrice(item['price']);
                          final category = (item['category'] ?? '').toString();

                          return _MenuTile(
                            title: item['name'].toString(),
                            subtitle:
                                '${drink ? 'Напиток' : 'Блюдо'}${category.isNotEmpty ? ' · $category' : ''}',
                            price: price,
                            imageUrl: url,
                            isDrink: drink,
                            onTap: () => _edit(existing: item),
                            onEdit: () => _edit(existing: item),
                            onDelete: () => _delete(item['id'] as int),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String price;
  final String imageUrl;
  final bool isDrink;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MenuTile({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.imageUrl,
    required this.isDrink,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => _placeholder(),
                        )
                      : _placeholder(),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Row(
                        children: [
                          _TileAction(
                            icon: Icons.edit_outlined,
                            tooltip: 'Редактировать',
                            onTap: onEdit,
                          ),
                          const SizedBox(width: 6),
                          _TileAction(
                            icon: Icons.delete_outline,
                            tooltip: 'Удалить',
                            color: AppColors.error,
                            onTap: onDelete,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  if (price.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      price,
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.background,
      alignment: Alignment.center,
      child: Icon(
        isDrink ? Icons.local_bar_outlined : Icons.restaurant_outlined,
        color: AppColors.accent.withValues(alpha: 0.6),
        size: 38,
      ),
    );
  }
}

class _TileAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;

  const _TileAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppColors.text,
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
            padding: const EdgeInsets.all(7),
            child: Icon(icon, color: color, size: 17),
          ),
        ),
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
