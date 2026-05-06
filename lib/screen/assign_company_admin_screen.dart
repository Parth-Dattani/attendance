import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/controller/attendance_controller.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:flutter/material.dart';
import 'package:connect_now/utils/user_role_utils.dart';
import 'package:get/get.dart';

/// Admin-only: set or clear `users.companyId` (must match `companies/{id}`).
class AssignCompanyAdminScreen extends StatefulWidget {
  static const pageId = '/AssignCompanyAdminScreen';

  const AssignCompanyAdminScreen({super.key});

  @override
  State<AssignCompanyAdminScreen> createState() =>
      _AssignCompanyAdminScreenState();
}

class _AssignCompanyAdminScreenState extends State<AssignCompanyAdminScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<_UserRow> _users = [];
  List<String> _companyIds = [];
  bool _isSuperAdmin = false;
  String? _adminCompanyId;

  @override
  void initState() {
    super.initState();
    _ensureAdminAndLoad();
  }

  Future<void> _ensureAdminAndLoad() async {
    final uid = AppSession.userId;
    if (uid == null || uid.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Not signed in.';
      });
      return;
    }
    final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final role = normalizedUserRole(userDoc.data()?['role']);
    if (role != 'admin' && role != 'super_admin') {
      setState(() {
        _loading = false;
        _error = 'Only admins or super admins can assign companies.';
      });
      return;
    }
    _isSuperAdmin = role == 'super_admin';
    _adminCompanyId = userDoc.data()?['companyId']?.toString().trim();
    await _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final companiesSnap =
          await FirebaseFirestore.instance.collection('companies').get();
      _companyIds = companiesSnap.docs.map((d) => d.id).toList()..sort();

      final usersSnap =
          await FirebaseFirestore.instance.collection('users').get();
      final rows = usersSnap.docs.map((d) {
        final m = d.data();
        return _UserRow(
          uid: d.id,
          name: m['name']?.toString() ?? '—',
          email: m['email']?.toString() ?? '',
          role: m['role']?.toString() ?? 'user',
          companyId: m['companyId']?.toString().trim(),
        );
      }).toList();
      rows.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      var filtered = rows;
      if (!_isSuperAdmin) {
        final my = _adminCompanyId;
        if (my != null && my.isNotEmpty) {
          final me = AppSession.userId;
          filtered = rows
              .where(
                (r) =>
                    r.uid == me ||
                    r.companyId == null ||
                    r.companyId!.isEmpty ||
                    r.companyId == my,
              )
              .toList();
        }
      }

      setState(() {
        _users = filtered;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Load failed: $e';
      });
    }
  }

  Future<void> _applyCompany(_UserRow user, String? newCompanyId) async {
    setState(() => _saving = true);
    try {
      final ref =
          FirebaseFirestore.instance.collection('users').doc(user.uid);
      if (newCompanyId == null || newCompanyId.isEmpty) {
        await ref.update({'companyId': FieldValue.delete()});
      } else {
        await ref.update({'companyId': newCompanyId});
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newCompanyId == null || newCompanyId.isEmpty
                ? 'Cleared company for ${user.name}'
                : 'Set ${user.name} → $newCompanyId',
          ),
          backgroundColor: Colors.green.shade700,
        ),
      );

      await _reload();

      final me = AppSession.userId;
      if (me == user.uid && Get.isRegistered<AttendanceController>()) {
        await Get.find<AttendanceController>().fetchOfficeLocation();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openPicker(_UserRow user) {
    final orphan = user.companyId;
    final hasOrphan = orphan != null &&
        orphan.isNotEmpty &&
        !_companyIds.contains(orphan);
    String? choice = user.companyId;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    user.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email.isEmpty ? user.role : '${user.email} · ${user.role}',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  const Text('Company (office location)'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    value: choice,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Select company',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('None — use global office_location'),
                      ),
                      if (hasOrphan)
                        DropdownMenuItem<String?>(
                          value: orphan,
                          child: Text(
                            '$orphan (not in companies — fix in Company office)',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ..._companyIds.map(
                        (id) => DropdownMenuItem<String?>(
                          value: id,
                          child: Text(id),
                        ),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (v) => setModalState(() => choice = v),
                  ),
                  if (_companyIds.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'No companies yet. Add one in Company office first.',
                      style: TextStyle(fontSize: 12, color: Colors.orange[800]),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final v = choice;
                            final prev = user.companyId;
                            final same = (v == null || v.isEmpty) &&
                                (prev == null || prev.isEmpty);
                            final same2 = v != null &&
                                v.isNotEmpty &&
                                v == prev;
                            if (same || same2) {
                              Navigator.of(context).pop();
                              return;
                            }
                            await _applyCompany(user, v);
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: ColorsConfig.blueBorderColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Save'),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assign company'),
        backgroundColor: ColorsConfig.appColor,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading || _saving ? null : _reload,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Text(
                        'Each user’s companyId must match a document in '
                        'companies/. Tap a user to change.',
                        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _users.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final u = _users[i];
                          final c = u.companyId;
                          final sub = c != null && c.isNotEmpty
                              ? 'Company: $c · ${u.role}'
                              : 'Global office · ${u.role}';
                          return ListTile(
                            title: Text(u.name),
                            subtitle: Text(
                              u.email.isEmpty ? sub : '${u.email}\n$sub',
                            ),
                            isThreeLine: u.email.isNotEmpty,
                            trailing: const Icon(Icons.chevron_right),
                            onTap: _saving ? null : () => _openPicker(u),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _UserRow {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String? companyId;

  _UserRow({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.companyId,
  });
}
