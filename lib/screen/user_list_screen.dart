import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/constant/text_style.dart';
import 'package:connect_now/service/laravel_client_api_service.dart';
import 'package:flutter/material.dart';

/// `GET /client/employees` — company employees (API spec).
class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  static const pageId = '/UserListScreen';

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  Future<List<Map<String, dynamic>>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() {
    return LaravelClientApiService.fetchEmployees();
  }

  void _reload() {
    setState(() => _future = _load());
  }

  Future<void> _pullRefresh() async {
    final f = _load();
    setState(() => _future = f);
    await f;
  }

  static String _name(Map<String, dynamic> m) =>
      m['name']?.toString().trim().isNotEmpty == true
          ? m['name'].toString().trim()
          : 'Employee #${m['id'] ?? '?'}';

  static String? _subtitle(Map<String, dynamic> m) {
    final parts = <String>[];
    final code = m['employee_code']?.toString().trim();
    if (code != null && code.isNotEmpty) parts.add(code);
    final des = m['designation']?.toString().trim();
    if (des != null && des.isNotEmpty) parts.add(des);
    final email = m['email']?.toString().trim();
    if (email != null && email.isNotEmpty) parts.add(email);
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Employees', style: CustomTextStyle.appBarText),
        backgroundColor: ColorsConfig.appColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text(
                      snap.error.toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[800]),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      style: FilledButton.styleFrom(
                        backgroundColor: ColorsConfig.appColor,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          final rows = snap.data ?? [];
          if (rows.isEmpty) {
            return Center(
              child: Text(
                'No employees returned from the API.',
                style: TextStyle(color: Colors.grey[600]),
              ),
            );
          }
          return RefreshIndicator(
            color: ColorsConfig.appColor,
            onRefresh: _pullRefresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: rows.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final m = rows[i];
                final title = _name(m);
                final sub = _subtitle(m);
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        ColorsConfig.appColor.withValues(alpha: 0.15),
                    child: Text(
                      title.isNotEmpty ? title[0].toUpperCase() : '?',
                      style: TextStyle(
                        color: ColorsConfig.appColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(title),
                  subtitle: sub == null ? null : Text(sub, maxLines: 3),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
