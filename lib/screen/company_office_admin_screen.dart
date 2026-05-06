import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/controller/attendance_controller.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:connect_now/utils/user_role_utils.dart';
import 'package:get/get.dart';

/// Admin-only: create/update `companies/{companyId}` (lat, lng, radius, name).
class CompanyOfficeAdminScreen extends StatefulWidget {
  static const pageId = '/CompanyOfficeAdminScreen';

  const CompanyOfficeAdminScreen({super.key});

  @override
  State<CompanyOfficeAdminScreen> createState() =>
      _CompanyOfficeAdminScreenState();
}

class _CompanyOfficeAdminScreenState extends State<CompanyOfficeAdminScreen> {
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _radius = TextEditingController();
  final _name = TextEditingController();
  final _newId = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<String> _companyIds = [];
  String? _selectedId;
  static const _addNew = '__new__';
  bool _isSuperAdmin = false;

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
        _error = 'Only admins or super admins can edit company offices.';
      });
      return;
    }
    _isSuperAdmin = role == 'super_admin';

    if (_isSuperAdmin) {
      await _loadCompanyList();
    } else {
      final cid = userDoc.data()?['companyId']?.toString().trim();
      if (cid == null || cid.isEmpty) {
        setState(() {
          _loading = false;
          _error =
              'Your account has no company assigned. Use Assign company (another admin) or ask a super admin.';
        });
        return;
      }
      setState(() {
        _companyIds = [cid];
        _selectedId = cid;
        _loading = false;
      });
      await _fillFromFirestore(cid);
    }
  }

  Future<void> _loadCompanyList() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final snap =
          await FirebaseFirestore.instance.collection('companies').get();
      final ids = snap.docs.map((d) => d.id).toList()..sort();

      String? nextSelected = _selectedId;
      if (ids.isEmpty) {
        nextSelected = _addNew;
      } else if (nextSelected == null ||
          (nextSelected != _addNew && !ids.contains(nextSelected))) {
        nextSelected = ids.first;
      }

      setState(() {
        _companyIds = ids;
        _selectedId = nextSelected;
        _loading = false;
      });

      if (ids.isNotEmpty && nextSelected != _addNew) {
        await _fillFromFirestore(nextSelected);
      } else if (mounted) {
        _lat.clear();
        _lng.clear();
        _radius.text = '1000';
        _name.clear();
        setState(() {});
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Could not load companies: $e';
      });
    }
  }

  Future<void> _fillFromFirestore(String id) async {
    final doc =
        await FirebaseFirestore.instance.collection('companies').doc(id).get();
    final d = doc.data();
    if (!mounted) return;
    if (d == null) {
      _lat.clear();
      _lng.clear();
      _radius.text = '1000';
      _name.clear();
      return;
    }
    _lat.text = '${d['lat'] ?? ''}';
    _lng.text = '${d['lng'] ?? ''}';
    _radius.text = '${d['radius'] ?? 1000}';
    _name.text = '${d['name'] ?? ''}';
  }

  Future<void> _onSelectCompany(String? id) async {
    setState(() {
      _selectedId = id;
      _newId.clear();
    });
    if (id != null && id != _addNew) {
      await _fillFromFirestore(id);
    } else if (id == _addNew) {
      _lat.clear();
      _lng.clear();
      _radius.text = '1000';
      _name.clear();
      if (mounted) setState(() {});
    }
  }

  String? get _dropdownValue {
    if (_selectedId == _addNew) return _addNew;
    if (_selectedId != null && _companyIds.contains(_selectedId)) {
      return _selectedId;
    }
    if (_companyIds.isNotEmpty) return _companyIds.first;
    return _addNew;
  }

  Future<void> _save() async {
    String companyId;
    if (_selectedId == _addNew) {
      companyId = _newId.text.trim();
      if (companyId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a company ID for the new office.')),
        );
        return;
      }
    } else if (_selectedId != null) {
      companyId = _selectedId!;
    } else {
      companyId = _newId.text.trim();
      if (companyId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Select a company or choose “Add new” and enter ID.'),
          ),
        );
        return;
      }
    }

    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    final radius = double.tryParse(_radius.text.trim());
    if (lat == null || lng == null || radius == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid numbers for lat, lng, radius.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        'lat': lat,
        'lng': lng,
        'radius': radius,
      };
      final n = _name.text.trim();
      if (n.isNotEmpty) data['name'] = n;

      await FirebaseFirestore.instance
          .collection('companies')
          .doc(companyId)
          .set(data, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved office for “$companyId”.'),
          backgroundColor: Colors.green.shade700,
        ),
      );

      await _loadCompanyList();
      setState(() {
        _selectedId = companyId;
        _newId.clear();
      });
      await _fillFromFirestore(companyId);

      if (Get.isRegistered<AttendanceController>()) {
        await Get.find<AttendanceController>().fetchOfficeLocation();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    _radius.dispose();
    _name.dispose();
    _newId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isSuperAdmin ? 'Companies & offices' : 'Company office'),
        backgroundColor: ColorsConfig.appColor,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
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
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isSuperAdmin
                            ? 'Super admin: create companies here. Company admins only edit their own office.'
                            : 'Your company’s attendance radius is stored at companies/{id}. '
                                'Only super admins can add new company IDs.',
                        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      ),
                      const SizedBox(height: 20),
                      if (_isSuperAdmin)
                        DropdownButtonFormField<String>(
                          value: _dropdownValue,
                          decoration: const InputDecoration(
                            labelText: 'Company',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            ..._companyIds.map(
                              (id) =>
                                  DropdownMenuItem(value: id, child: Text(id)),
                            ),
                            const DropdownMenuItem(
                              value: _addNew,
                              child: Text('+ Add new company'),
                            ),
                          ],
                          onChanged: (v) => _onSelectCompany(v),
                        )
                      else
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Your company'),
                          subtitle: Text(
                            _selectedId ?? '—',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      if (_isSuperAdmin && _selectedId == _addNew) ...[
                        const SizedBox(height: 16),
                        TextField(
                          controller: _newId,
                          decoration: const InputDecoration(
                            labelText: 'New company ID (document ID)',
                            hintText: 'e.g. acme_corp',
                            border: OutlineInputBorder(),
                          ),
                          textCapitalization: TextCapitalization.none,
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: _lat,
                        decoration: const InputDecoration(
                          labelText: 'Latitude',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^-?\d*\.?\d*'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _lng,
                        decoration: const InputDecoration(
                          labelText: 'Longitude',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^-?\d*\.?\d*'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _radius,
                        decoration: const InputDecoration(
                          labelText: 'Radius (meters)',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d*'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Display name (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(_saving ? 'Saving…' : 'Save office'),
                        style: FilledButton.styleFrom(
                          backgroundColor: ColorsConfig.blueBorderColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
