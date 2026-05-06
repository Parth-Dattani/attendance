import 'package:connect_now/config/face_api.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/constant/text_style.dart';
import 'package:connect_now/service/laravel_client_api_service.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'register_face_screen.dart';

/// `GET /client/employee-faces` — registrations + employees summary.
class EmployeeFacesScreen extends StatefulWidget {
  const EmployeeFacesScreen({super.key});

  static const pageId = '/EmployeeFacesScreen';

  @override
  State<EmployeeFacesScreen> createState() => _EmployeeFacesScreenState();
}

class _EmployeeFacesScreenState extends State<EmployeeFacesScreen> {
  Future<Map<String, dynamic>>? _future;
  bool _myOnly = false;

  Future<Map<String, dynamic>> _load() {
    return LaravelClientApiService.fetchEmployeeFaces(myOnly: _myOnly);
  }

  void _reload() {
    setState(() => _future = _load());
  }

  Future<void> _pullRefresh() async {
    final f = _load();
    setState(() => _future = f);
    await f;
  }

  /// True if [regs] includes a registration for [employeeId] with mobile / default model.
  static bool _employeeHasMobileRegistration(
    List<dynamic> regs,
    int employeeId,
  ) {
    for (final r in regs) {
      if (r is! Map) continue;
      final m = Map<String, dynamic>.from(r);
      final eid = (m['employee_id'] as num?)?.toInt();
      if (eid != employeeId) continue;
      final model = m['embedding_model']?.toString().trim();
      if (model == null ||
          model.isEmpty ||
          model == kEmbeddingModelMobile) {
        return true;
      }
    }
    return false;
  }

  Future<void> _confirmDelete(int id, String label) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete face registration?'),
        content: Text(label),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await LaravelClientApiService.deleteEmployeeFace(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration deleted.'),
            backgroundColor: Colors.green,
          ),
        );
      }
      _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Face registrations', style: CustomTextStyle.appBarText),
        backgroundColor: ColorsConfig.appColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: _myOnly ? 'Mine only' : 'All registrations',
            icon: Icon(
              _myOnly ? Icons.person : Icons.groups_outlined,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _myOnly = !_myOnly;
                _future = _load();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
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
                    Text(snap.error.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _reload,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          final data = snap.data ?? {};
          final regs = (data['registrations'] as List?) ?? [];
          final emps = (data['employees'] as List?) ?? [];
          final myEid = AppSession.resolvedEmployeeIdForFaceApi;
          final needsMobileFace = myEid != null &&
              !_employeeHasMobileRegistration(regs, myEid);

          return RefreshIndicator(
            onRefresh: _pullRefresh,
            color: ColorsConfig.appColor,
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (needsMobileFace)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Material(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        leading: Icon(Icons.phone_android,
                            color: Colors.amber.shade900),
                        title: const Text('Register face on this phone'),
                        subtitle: const Text(
                          'Attendance from this app uses ML Kit + FaceNet. '
                          'A web-only registration may not match — register here before check-in.',
                        ),
                        trailing: Icon(Icons.arrow_forward_ios,
                            size: 16, color: Colors.amber.shade900),
                        onTap: () =>
                            Get.toNamed(RegisterFaceScreen.pageId),
                      ),
                    ),
                  ),
                Text(
                  'Registrations (${regs.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                if (regs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Text(
                      'No face registrations.',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  )
                else
                  ...regs.map((raw) {
                    if (raw is! Map) return const SizedBox.shrink();
                    final m = Map<String, dynamic>.from(raw);
                    final id = (m['id'] as num?)?.toInt() ?? 0;
                    final name =
                        m['employee_name']?.toString() ?? 'Employee #$id';
                    final code = m['employee_code']?.toString() ?? '';
                    final sub = [
                      if (code.isNotEmpty) code,
                      m['embedding_model']?.toString(),
                      m['registered_at']?.toString(),
                    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(name),
                        subtitle: Text(sub, maxLines: 3),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: id > 0
                              ? () => _confirmDelete(id, 'Remove registration for $name?')
                              : null,
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 16),
                Text(
                  'Employees (${emps.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                if (emps.isEmpty)
                  Text(
                    'No employee summary in response.',
                    style: TextStyle(color: Colors.grey[600]),
                  )
                else
                  ...emps.map((raw) {
                    if (raw is! Map) return const SizedBox.shrink();
                    final m = Map<String, dynamic>.from(raw);
                    final name = m['name']?.toString() ?? '—';
                    final code = m['employee_code']?.toString() ?? '';
                    final has = m['has_face'] == true;
                    final id = (m['id'] as num?)?.toInt();
                    final isSelf = myEid != null && id == myEid;
                    final mobileOk =
                        id != null && _employeeHasMobileRegistration(regs, id);
                    final showRegisterSelf =
                        isSelf && !mobileOk;
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        has ? Icons.face : Icons.face_outlined,
                        color: has ? Colors.green : Colors.grey,
                      ),
                      title: Text(name),
                      subtitle: Text(
                        [
                          if (code.isNotEmpty) code,
                          if (has) 'Face registered (API)' else 'No face',
                          if (showRegisterSelf) 'Register on this phone',
                        ].join(' · '),
                      ),
                      trailing: showRegisterSelf
                          ? TextButton(
                              onPressed: () => Get.toNamed(
                                RegisterFaceScreen.pageId,
                              ),
                              child: const Text('Register'),
                            )
                          : null,
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}
