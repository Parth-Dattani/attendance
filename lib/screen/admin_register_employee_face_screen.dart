import 'dart:io';

import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/config/face_api.dart';
import 'package:connect_now/constant/text_style.dart';
import 'package:connect_now/screen/face_capture_screen.dart';
import 'package:connect_now/service/face_match_service.dart';
import 'package:connect_now/service/laravel_client_api_service.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:connect_now/utils/user_role_utils.dart';
import 'package:flutter/material.dart';

class _AdminPayload {
  _AdminPayload(this.isAdmin, this.employees, this.hasFaceByEmployeeId);
  final bool isAdmin;
  final List<Map<String, dynamic>> employees;
  final Map<int, bool> hasFaceByEmployeeId;
}

/// Admin: pick employee from `GET /client/employees`, register via `POST /client/employee-faces`.
class AdminRegisterEmployeeFaceScreen extends StatefulWidget {
  static const pageId = '/AdminRegisterEmployeeFaceScreen';

  const AdminRegisterEmployeeFaceScreen({super.key});

  @override
  State<AdminRegisterEmployeeFaceScreen> createState() =>
      _AdminRegisterEmployeeFaceScreenState();
}

class _AdminRegisterEmployeeFaceScreenState
    extends State<AdminRegisterEmployeeFaceScreen> {
  Future<_AdminPayload>? _payload;
  int? _employeeId;
  String? _employeeName;
  String? _referenceImageUrl;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _payload = _loadPayload();
  }

  Future<bool> _isAdmin() async {
    if (isAdminLikeRole(AppSession.cachedApiRole)) return true;
    final uid = AppSession.userId;
    if (uid == null || uid.isEmpty) return false;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    return doc.exists && isAdminLikeRole(doc.data()?['role']);
  }

  Future<_AdminPayload> _loadPayload() async {
    if (!await _isAdmin()) {
      return _AdminPayload(false, [], {});
    }
    final list = await LaravelClientApiService.fetchEmployees();
    final faces =
        await LaravelClientApiService.fetchEmployeeFaces(myOnly: false);
    final byId = <int, bool>{};
    final emps = (faces['employees'] as List?) ?? [];
    for (final raw in emps) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      final id = (m['id'] as num?)?.toInt();
      if (id != null) {
        byId[id] = m['has_face'] == true;
      }
    }
    return _AdminPayload(true, list, byId);
  }

  Future<void> _loadReferenceForEmployee(int id) async {
    try {
      final d =
          await LaravelClientApiService.fetchEmployeeFaces(myOnly: false);
      final regs = (d['registrations'] as List?) ?? [];
      for (final raw in regs) {
        if (raw is! Map) continue;
        final m = Map<String, dynamic>.from(raw);
        if ((m['employee_id'] as num?)?.toInt() == id) {
          final url = m['reference_image_url']?.toString();
          if (mounted) setState(() => _referenceImageUrl = url);
          return;
        }
      }
      if (mounted) setState(() => _referenceImageUrl = null);
    } catch (_) {
      if (mounted) setState(() => _referenceImageUrl = null);
    }
  }

  void _selectEmployee(int id, String name) {
    setState(() {
      _employeeId = id;
      _employeeName = name;
      _referenceImageUrl = null;
    });
    _loadReferenceForEmployee(id);
  }

  void _clearSelection() {
    setState(() {
      _employeeId = null;
      _employeeName = null;
      _referenceImageUrl = null;
    });
  }

  Future<void> _captureAndSave() async {
    final id = _employeeId;
    if (id == null || !AppSession.isLoggedIn) return;

    final XFile? image = await Navigator.of(context).push<XFile>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const FaceCaptureScreen(),
      ),
    );
    if (image == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final embedding =
          await FaceMatchService.embeddingFromFile(File(image.path));
      await LaravelClientApiService.registerEmployeeFace(
        employeeId: id,
        embedding: embedding,
      );
      if (!mounted) return;
      await _loadReferenceForEmployee(id);
      if (!mounted) return;
      setState(() => _busy = false);
      setState(() => _payload = _loadPayload());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Face saved for $_employeeName (API).'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  static int? _empIntId(Map<String, dynamic> m) {
    final v = m['id'];
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '');
  }

  static String _empName(Map<String, dynamic> m) {
    final n = m['name']?.toString().trim();
    if (n != null && n.isNotEmpty) return n;
    final id = _empIntId(m);
    return 'Employee #${id ?? '?'}';
  }

  @override
  Widget build(BuildContext context) {
    if (!AppSession.isLoggedIn) {
      return const Scaffold(
        body: Center(child: Text('Not signed in')),
      );
    }

    if (_employeeId != null) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Register face', style: CustomTextStyle.appBarText),
          backgroundColor: ColorsConfig.appColor,
          iconTheme: const IconThemeData(color: Colors.white),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _busy ? null : _clearSelection,
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _employeeName ?? 'Employee',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Native registration omits embedding_model; server uses '
                '$kEmbeddingModelMobile. Never send $kEmbeddingModelWeb from this app.',
                style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              ),
              const SizedBox(height: 20),
              if (_referenceImageUrl != null) ...[
                const Text(
                  'Reference photo (server)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.network(
                      _referenceImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: Colors.grey.shade200,
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              FilledButton.icon(
                onPressed: _busy ? null : _captureAndSave,
                style: FilledButton.styleFrom(
                  backgroundColor: ColorsConfig.blueBorderColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.camera_alt),
                label: Text(_busy ? 'Saving…' : 'Capture & register / update face'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Register employee face', style: CustomTextStyle.appBarText),
        backgroundColor: ColorsConfig.appColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => setState(() => _payload = _loadPayload()),
          ),
        ],
      ),
      body: FutureBuilder<_AdminPayload>(
        future: _payload,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(snap.error.toString(), textAlign: TextAlign.center),
              ),
            );
          }
          final p = snap.data;
          if (p == null || !p.isAdmin) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Only an admin can register an employee’s face.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (p.employees.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No employees returned from GET /client/employees.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  'Choose an employee, then capture their face on this device.',
                  style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: p.employees.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final m = p.employees[i];
                    final id = _empIntId(m);
                    final name = _empName(m);
                    final code = m['employee_code']?.toString() ?? '';
                    final hasFace =
                        id != null && (p.hasFaceByEmployeeId[id] == true);
                    if (id == null) {
                      return const ListTile(
                        title: Text('Invalid employee row (missing id)'),
                      );
                    }
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            ColorsConfig.appColor.withValues(alpha: 0.15),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: TextStyle(
                            color: ColorsConfig.appColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(name),
                      subtitle: Text(
                        [
                          if (code.isNotEmpty) code,
                          m['designation']?.toString() ?? '',
                          hasFace ? 'Face registered — tap to update' : 'No face — tap to register',
                        ].where((s) => s.isNotEmpty).join('\n'),
                        maxLines: 4,
                      ),
                      trailing: const Icon(Icons.face_retouching_natural),
                      onTap: () => _selectEmployee(id, name),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
