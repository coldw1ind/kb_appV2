import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/api/api_config.dart';
import 'package:flutter_application_1/api/auth_state.dart';
import 'package:flutter_application_1/theme/app_colors.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = AuthState.id;
    if (id == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/notifications?user_id=$id'));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      setState(() {
        _items = ((body['notifications'] ?? []) as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
      await http.post(
        Uri.parse('${ApiConfig.baseUrl}/notifications/read'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': id}),
      );
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  IconData _icon(String kind) {
    if (kind == 'schedule') return Icons.calendar_month_outlined;
    if (kind == 'news') return Icons.campaign_outlined;
    return Icons.notifications_none;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.club.background,
      appBar: AppBar(
        title: const Text('Уведомления', style: TextStyle(fontFamily: "Roboto")),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: context.club.accent))
          : _items.isEmpty
              ? Center(child: Text('Пока пусто', style: TextStyle(color: context.club.textMuted)))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final n = _items[i];
                    final unread = n['read'] != true;
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: unread ? context.club.accent.withValues(alpha: 0.08) : context.club.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: unread ? context.club.accent.withValues(alpha: 0.3) : context.club.line),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(_icon(n['kind'].toString()), color: context.club.accent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(n['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text(n['body'].toString(), style: TextStyle(color: context.club.textMuted, height: 1.3)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
