// lib/department.dart
//
// Department-side portal for viewing and updating grievances
// assigned to a specific department.
//
// No separate backend changes needed - this reuses:
//   - ApiService.fetchAllGrievances()
//   - ApiService.updateGrievance()
//
// Flow:
//   Department Login -> Select Department -> Dashboard ->
//   View grievances assigned to that department -> Update status/remark.

import 'package:flutter/material.dart';

import 'models/grievance_model.dart';
import 'services/api_service.dart';

/// Department options should match your assignedDepartment values
/// used in Admin Portal.
const List<String> kDeptPortalOptions = [
  'Facilities Department',
  'IT Department',
  'HR Department',
  'Municipal Works',
  'Traffic & Transport',
];

/// Duplicate of color helper (simple, avoids circular imports)
Color getDeptStatusColor(String? status) {
  switch (status) {
    case 'New':
      return Colors.red;
    case 'In Progress':
    case 'Awaiting User Reply':
      return Colors.orange;
    case 'Resolved':
      return Colors.green;
    case 'Closed (No Action)':
      return Colors.grey;
    default:
      return Colors.blueGrey;
  }
}

/// Duplicate of status options used in admin
const List<String> kDeptStatusOptions = [
  'New',
  'In Progress',
  'Awaiting User Reply',
  'On Hold',
  'Resolved',
  'Closed (No Action)',
];

// ======================================================
// Department Login Page
// ======================================================

class DepartmentLoginPage extends StatefulWidget {
  const DepartmentLoginPage({super.key});

  @override
  State<DepartmentLoginPage> createState() => _DepartmentLoginPageState();
}

class _DepartmentLoginPageState extends State<DepartmentLoginPage> {
  String? _selectedDepartment;
  final TextEditingController _passwordCtrl =
  TextEditingController(text: 'dept123'); // demo password

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _tryLogin() {
    if (_selectedDepartment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a department')),
      );
      return;
    }

    // Simple demo auth: any dept + fixed password "dept123"
    if (_passwordCtrl.text.trim() != 'dept123') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid department password')),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DepartmentDashboard(
          departmentName: _selectedDepartment!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 6,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [
                    Colors.indigo[700]!,
                    Colors.teal[400]!,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Department Login',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Access grievances assigned to your department',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Select Department',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedDepartment,
                        isExpanded: true,
                        hint: const Text('Choose your department'),
                        items: kDeptPortalOptions
                            .map(
                              (d) => DropdownMenuItem(
                            value: d,
                            child: Text(d),
                          ),
                        )
                            .toList(),
                        onChanged: (v) {
                          setState(() => _selectedDepartment = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Department Password (demo: dept123)',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      hintText: 'Enter department password',
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon:
                      const Icon(Icons.lock_outline, color: Colors.grey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _tryLogin,
                      icon: const Icon(Icons.login),
                      label: const Text('Login as Department'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.indigo[700],
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Note: This is a demo departmental login. In a real system, each department would have its own credentials.',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// Department Dashboard
// ======================================================

class DepartmentDashboard extends StatefulWidget {
  final String departmentName;

  const DepartmentDashboard({super.key, required this.departmentName});

  @override
  State<DepartmentDashboard> createState() => _DepartmentDashboardState();
}

class _DepartmentDashboardState extends State<DepartmentDashboard> {
  bool _loading = false;
  String? _error;
  List<GrievanceModel> _all = [];

  List<GrievanceModel> get _deptGrievances => _all
      .where((g) => (g.assignedDepartment ?? '') == widget.departmentName)
      .toList();

  int get totalDept => _deptGrievances.length;
  int get newDept =>
      _deptGrievances.where((g) => g.status == 'New').length;
  int get inProgressDept =>
      _deptGrievances.where((g) => g.status == 'In Progress').length;
  int get resolvedDept =>
      _deptGrievances.where((g) => g.status == 'Resolved').length;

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
      _all = await ApiService.fetchAllGrievances();
      setState(() {});
    } catch (e) {
      setState(() {
        _error = 'Error loading department grievances: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _refresh() => _load();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Dept: ${widget.departmentName}'),
        backgroundColor: Colors.indigo[700],
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const DepartmentLoginPage(),
                ),
                    (r) => false,
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            _error!,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      )
          : _buildDashboardBody(),
    );
  }

  Widget _buildDashboardBody() {
    final list = _deptGrievances;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _metricCard(
                  'Total',
                  totalDept,
                  Icons.list_alt,
                  Colors.blueGrey,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metricCard(
                  'New',
                  newDept,
                  Icons.warning_amber,
                  Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _metricCard(
                  'In Progress',
                  inProgressDept,
                  Icons.directions_run,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metricCard(
                  'Resolved',
                  resolvedDept,
                  Icons.check_circle_outline,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Assigned Grievances',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No grievances assigned to this department yet.'),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final g = list[index];
                return Card(
                  margin:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: ListTile(
                    leading: Icon(
                      Icons.assignment_turned_in,
                      color: getDeptStatusColor(g.status),
                    ),
                    title: Text('${g.id ?? '-'} • ${g.title}'),
                    subtitle: Text(
                      'Citizen: ${g.userName}\nStatus: ${g.status ?? 'Unknown'}',
                    ),
                    isThreeLine: true,
                    onTap: () async {
                      final updated = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DepartmentGrievanceDetailScreen(
                            grievance: g,
                            departmentName: widget.departmentName,
                          ),
                        ),
                      );
                      if (updated == true) {
                        _refresh();
                      }
                    },
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _metricCard(
      String title,
      int value,
      IconData icon,
      Color color,
      ) {
    return Card(
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, size: 26, color: color),
            const SizedBox(height: 6),
            Text(
              value.toString(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(title),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// Department Grievance Detail Screen
// ======================================================

class DepartmentGrievanceDetailScreen extends StatefulWidget {
  final GrievanceModel grievance;
  final String departmentName;

  const DepartmentGrievanceDetailScreen({
    super.key,
    required this.grievance,
    required this.departmentName,
  });

  @override
  State<DepartmentGrievanceDetailScreen> createState() =>
      _DepartmentGrievanceDetailScreenState();
}

class _DepartmentGrievanceDetailScreenState
    extends State<DepartmentGrievanceDetailScreen> {
  late String _status;
  late TextEditingController _deptRemarkCtrl;
  bool _changed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = widget.grievance.status ?? 'New';
    _deptRemarkCtrl = TextEditingController(
      text: widget.grievance.adminResolutionRemark ?? '',
    );
  }

  @override
  void dispose() {
    _deptRemarkCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (widget.grievance.id == null || widget.grievance.id!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid grievance ID')),
      );
      return;
    }

    if (!_changed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No changes made')),
      );
      Navigator.pop(context, false);
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final remark = _deptRemarkCtrl.text.trim().isNotEmpty
          ? '[Dept: ${widget.departmentName}] ${_deptRemarkCtrl.text.trim()}'
          : 'Updated by ${widget.departmentName} – Status: $_status';

      final updated = await ApiService.updateGrievance(
        businessId: widget.grievance.id!,
        status: _status,
        assignedDepartment: widget.departmentName,
        adminResolutionRemark: remark,
      );

      // Note: Admin portal uses same field adminResolutionRemark,
      // so admin will see this department message in the detail view.

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Update sent to admin successfully')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update grievance: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.grievance;
    return Scaffold(
      appBar: AppBar(
        title: Text('${g.id ?? ''} • Dept View'),
        backgroundColor: Colors.indigo[700],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Chip(
                              label: Text(g.status ?? 'Unknown'),
                              backgroundColor: getDeptStatusColor(g.status)
                                  .withOpacity(0.15),
                              labelStyle: TextStyle(
                                color: getDeptStatusColor(g.status),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Citizen: ${g.userName}'),
                        if ((g.address ?? '').isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('Address: ${g.address}'),
                        ],
                        const SizedBox(height: 8),
                        const Text(
                          'Description:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(g.description),
                        const SizedBox(height: 8),
                        const Text(
                          'Current Admin/Dept Remark:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          (g.adminResolutionRemark ?? '').isEmpty
                              ? 'No remark yet.'
                              : g.adminResolutionRemark!,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Department Update',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Update Status',
                            border: OutlineInputBorder(),
                          ),
                          value: _status,
                          items: kDeptStatusOptions
                              .map(
                                (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s),
                            ),
                          )
                              .toList(),
                          onChanged: (v) {
                            setState(() {
                              _status = v!;
                              _changed = true;
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Message to Admin (also visible to citizen):',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _deptRemarkCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText:
                            'Describe work progress / action taken...',
                          ),
                          onChanged: (_) => setState(() => _changed = true),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _saving ? null : _save,
                            icon: const Icon(Icons.send),
                            label: Text(
                              _saving
                                  ? 'Sending update...'
                                  : 'Send Update to Admin',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.indigo[700],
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
          if (_saving)
            Container(
              color: Colors.black.withOpacity(0.2),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
