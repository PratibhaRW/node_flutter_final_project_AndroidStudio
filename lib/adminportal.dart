// lib/adminportal.dart
//
// Admin-side portal for viewing and managing grievances.
// Connected to Node.js + MongoDB backend via ApiService.
//
// Flows:
//  - Admin login (strict: abc@gmail.com / abc@29)
//  - Dashboard with metrics
//  - View list of all grievances / filtered by status
//  - Open detail screen, update status, assign department, add remark
//  - View uploaded images from /uploads folder

import 'dart:convert';
import 'package:flutter/material.dart';

import 'models/grievance_model.dart';
import 'services/api_service.dart';

// NEW: Department portal import
import 'department.dart';

// ---------------- Shared Config ----------------

const List<String> kDepartmentOptions = [
  'Unassigned',
  'Facilities Department',
  'IT Department',
  'HR Department',
  'Municipal Works',
  'Traffic & Transport',
];

const List<String> kStatusOptions = [
  'New',
  'In Progress',
  'Awaiting User Reply',
  'On Hold',
  'Resolved',
  'Closed (No Action)',
];

Color getStatusColor(String? status) {
  switch (status) {
    case 'New':
      return Colors.red;
    case 'In Progress':
    case 'Awaiting User Reply':
      return Colors.amber.shade800;
    case 'Resolved':
      return Colors.green;
    case 'Closed (No Action)':
      return Colors.grey;
    default:
      return Colors.blueGrey;
  }
}

// Global list loaded from backend (used across dashboard & lists)
List<GrievanceModel> grievances = [];

// ======================================================
//  Admin Login Page  (STRICT – fixed credentials, no autofill)
//  Only email: abc@gmail.com
//  Only password: abc@29
// ======================================================

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _submitAdminLogin() {
    if (!_formKey.currentState!.validate()) {
      _showError('Please enter email and password.');
      return;
    }

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    // ✅ HARD CODED ADMIN CREDENTIALS
    if (email == 'abc@gmail.com' && password == 'abc@29') {
      // Go to real admin dashboard
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const AdminDashboard(),
        ),
      );
    } else {
      _showError('Invalid admin credentials.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              Colors.deepPurple,
              Colors.indigo.shade400,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Admin Login",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                "Restricted access for authorized staff only",
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 18),

              // EMAIL
              const Text(
                "Admin Email",
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailCtrl,
                validator: (v) =>
                (v == null || v.isEmpty) ? 'Email is required' : null,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const <String>[], // 🔒 turn off autofill hints
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: 'Enter admin email',
                  filled: true,
                  fillColor: Colors.white,
                  prefixIcon: const Icon(Icons.email, color: Colors.grey),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                ),
              ),
              const SizedBox(height: 12),

              // PASSWORD
              const Text(
                "Password",
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _passwordCtrl,
                validator: (v) =>
                (v == null || v.isEmpty) ? 'Password is required' : null,
                obscureText: _obscure,
                enableSuggestions: false,
                autocorrect: false,
                autofillHints: const <String>[], // 🔒 no password autofill
                decoration: InputDecoration(
                  hintText: 'Enter admin password',
                  filled: true,
                  fillColor: Colors.white,
                  prefixIcon: const Icon(Icons.lock, color: Colors.grey),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscure = !_obscure;
                      });
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitAdminLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.deepPurple,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Sign In as Admin",
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================
//  Admin Dashboard
// ======================================================

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  bool _loading = false;
  String? _error;

  List<GrievanceModel> get _all => grievances;

  int get totalGrievances => _all.length;
  int get pendingGrievances =>
      _all.where((g) => g.status == 'New').length;
  int get inProgressGrievances =>
      _all.where((g) => g.status == 'In Progress').length;
  int get resolvedGrievances =>
      _all.where((g) => g.status == 'Resolved').length;

  @override
  void initState() {
    super.initState();
    _loadFromBackend();
  }

  Future<void> _loadFromBackend() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await ApiService.fetchAllGrievances();
      grievances = list;
      setState(() {});
    } catch (e) {
      _error = 'Error loading grievances: $e';
      setState(() {});
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _refresh() => _loadFromBackend();

  @override
  Widget build(BuildContext context) {
    final actionRequired = _all
        .where((g) =>
    g.status == 'New' ||
        (g.assignedDepartment ?? 'Unassigned') == 'Unassigned')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.red[700],
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: 'Refresh',
          ),

          // NEW: Quick navigation to Department Portal
          IconButton(
            icon: const Icon(Icons.account_tree_outlined),
            tooltip: 'Department Portal',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DepartmentLoginPage(),
                ),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                  const Scaffold(body: Center(child: Text('Logged out'))),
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
          padding: const EdgeInsets.all(16),
          child: Text(
            _error!,
            style: const TextStyle(color: Colors.red, fontSize: 16),
          ),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _metricCard(
                    'Total',
                    totalGrievances,
                    Icons.list_alt,
                    Colors.blueGrey,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GrievanceListScreen(
                            onUpdate: _refresh,
                            statusFilter: 'All',
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricCard(
                    'New/Pending',
                    pendingGrievances,
                    Icons.warning_amber,
                    Colors.red,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GrievanceListScreen(
                            onUpdate: _refresh,
                            statusFilter: 'New',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _metricCard(
                    'In Progress',
                    inProgressGrievances,
                    Icons.directions_run_outlined,
                    Colors.amber,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GrievanceListScreen(
                            onUpdate: _refresh,
                            statusFilter: 'In Progress',
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricCard(
                    'Resolved',
                    resolvedGrievances,
                    Icons.check_circle_outline,
                    Colors.green,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GrievanceListScreen(
                            onUpdate: _refresh,
                            statusFilter: 'Resolved',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Action Required (New & Unassigned)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const Divider(),
            ...actionRequired.map(_listTileForGrievance),
            if (actionRequired.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No immediate action required ✅'),
                ),
              ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GrievanceListScreen(
                        onUpdate: _refresh,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.format_list_numbered),
                label: const Text('View All Grievances'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[700],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricCard(
      String title,
      int value,
      IconData icon,
      Color color, {
        VoidCallback? onTap,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 4,
        child: Container(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, size: 28, color: color),
              const SizedBox(height: 8),
              Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 6),
              Text(title),
            ],
          ),
        ),
      ),
    );
  }

  Widget _listTileForGrievance(GrievanceModel g) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(Icons.report_problem, color: getStatusColor(g.status)),
        title: Text(g.title),
        subtitle: Text(
          'By ${g.userName} • Dept: ${g.assignedDepartment ?? 'Unassigned'}',
        ),
        trailing: Chip(
          label: Text(g.status ?? 'Unknown'),
          backgroundColor: getStatusColor(g.status).withOpacity(0.15),
          labelStyle: TextStyle(color: getStatusColor(g.status)),
        ),
        onTap: () async {
          final updated = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GrievanceDetailScreen(grievance: g),
            ),
          );
          if (updated == true) {
            _refresh();
          }
        },
      ),
    );
  }
}

// ======================================================
//  Grievance List Screen (Admin)
// ======================================================

class GrievanceListScreen extends StatefulWidget {
  final VoidCallback onUpdate;
  final String? statusFilter; // 'All', 'New', 'In Progress', etc.
  final String? userFilter; // optional (future – filter by citizen)

  const GrievanceListScreen({
    super.key,
    required this.onUpdate,
    this.statusFilter,
    this.userFilter,
  });

  @override
  State<GrievanceListScreen> createState() => _GrievanceListScreenState();
}

class _GrievanceListScreenState extends State<GrievanceListScreen> {
  String _search = '';
  String _selectedStatus = 'All';

  @override
  void initState() {
    super.initState();
    if (widget.statusFilter != null) {
      _selectedStatus = widget.statusFilter!;
    }
  }

  List<GrievanceModel> get filtered {
    return grievances.where((g) {
      final matchesStatus =
          _selectedStatus == 'All' || g.status == _selectedStatus;
      final matchesUser =
          widget.userFilter == null || g.userName == widget.userFilter;
      final q = _search.toLowerCase();
      final matchesSearch = _search.isEmpty ||
          g.title.toLowerCase().contains(q) ||
          (g.id ?? '').toLowerCase().contains(q) ||
          g.userName.toLowerCase().contains(q);
      return matchesStatus && matchesUser && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Grievances'),
        backgroundColor: Colors.red[700],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by id, title, user',
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _selectedStatus,
                  items: ['All', ...kStatusOptions]
                      .map(
                        (s) => DropdownMenuItem(
                      value: s,
                      child: Text(s),
                    ),
                  )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedStatus = v!),
                ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('No grievances found.'))
                : ListView.builder(
              itemCount: list.length,
              itemBuilder: (c, i) {
                final g = list[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 6),
                  child: ListTile(
                    leading: Icon(
                      Icons.assignment,
                      color: getStatusColor(g.status),
                    ),
                    title: Text('${g.id ?? '-'} • ${g.title}'),
                    subtitle: Text(
                      'By ${g.userName} • '
                          '${g.dateSubmitted?.day ?? '-'} / '
                          '${g.dateSubmitted?.month ?? '-'} / '
                          '${g.dateSubmitted?.year ?? '-'}',
                    ),
                    trailing: Text(
                      g.status ?? '',
                      style: TextStyle(
                        color: getStatusColor(g.status),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onTap: () async {
                      final updated = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              GrievanceDetailScreen(grievance: g),
                        ),
                      );
                      if (updated == true) widget.onUpdate();
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
//  Grievance Detail Screen (Admin)
// ======================================================

class GrievanceDetailScreen extends StatefulWidget {
  final GrievanceModel grievance;

  const GrievanceDetailScreen({super.key, required this.grievance});

  @override
  State<GrievanceDetailScreen> createState() =>
      _GrievanceDetailScreenState();
}

class _GrievanceDetailScreenState extends State<GrievanceDetailScreen> {
  late String _status;
  late String _department;
  late TextEditingController _adminRemarkCtrl;
  bool _changed = false;
  final TextEditingController _deptReplyCtrl = TextEditingController();
  bool _saving = false;

  // Local-only department replies (demo, not in DB)
  final List<String> _departmentReplies = [];

  @override
  void initState() {
    super.initState();
    _status = widget.grievance.status ?? 'New';
    _department = widget.grievance.assignedDepartment ?? 'Unassigned';
    _adminRemarkCtrl = TextEditingController(
      text: (widget.grievance.adminResolutionRemark == 'Awaiting action.' ||
          widget.grievance.adminResolutionRemark == null)
          ? ''
          : widget.grievance.adminResolutionRemark,
    );
  }

  @override
  void dispose() {
    _adminRemarkCtrl.dispose();
    _deptReplyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_changed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No changes made.')),
      );
      Navigator.pop(context, false);
      return;
    }

    if (widget.grievance.id == null || widget.grievance.id!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid grievance ID (no GRV id).')),
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final remark = _adminRemarkCtrl.text.trim().isNotEmpty
          ? _adminRemarkCtrl.text.trim()
          : 'Status updated to $_status by admin.';

      // Call API to update on backend
      final updated = await ApiService.updateGrievance(
        businessId: widget.grievance.id!, // GRV-xxxx
        status: _status,
        assignedDepartment: _department,
        adminResolutionRemark: remark,
      );

      // Update in-memory list as well
      final idx =
      grievances.indexWhere((g) => g.id == widget.grievance.id);
      if (idx != -1) {
        grievances[idx] = updated;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Updated successfully')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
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

  // Demo-only method: local department reply, not saved to DB
  void _simulateDeptReply() {
    final text = _deptReplyCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a department reply text first (internal).'),
        ),
      );
      return;
    }
    setState(() {
      _departmentReplies.add(
        '${DateTime.now().toLocal().toString().split('.')[0]} - $text',
      );
      _deptReplyCtrl.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Department reply added locally (not in DB).'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.grievance;

    return Scaffold(
      appBar: AppBar(
        title: Text('${g.id ?? ''} - Details'),
        backgroundColor: Colors.red[700],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // SUMMARY CARD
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
                              backgroundColor:
                              getStatusColor(g.status).withOpacity(0.15),
                              labelStyle: TextStyle(
                                color: getStatusColor(g.status),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Submitted by: ${g.userName} • '
                              '${g.dateSubmitted?.day ?? '-'} / '
                              '${g.dateSubmitted?.month ?? '-'} / '
                              '${g.dateSubmitted?.year ?? '-'}',
                        ),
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
                          'Admin Visible Remark (to citizen):',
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

                // ATTACHED IMAGES
                if (g.imageUrls.isNotEmpty) ...[
                  const Text(
                    'Attached Images',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: g.imageUrls.length,
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemBuilder: (context, index) {
                      final imgUrl =
                      ApiService.buildImageUrl(g.imageUrls[index]);
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imgUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                          const Center(child: Icon(Icons.broken_image)),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // ADMIN ACTIONS
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Admin Actions',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Assign Department',
                            border: OutlineInputBorder(),
                          ),
                          value: _department,
                          items: kDepartmentOptions
                              .map(
                                (d) => DropdownMenuItem(
                              value: d,
                              child: Text(d),
                            ),
                          )
                              .toList(),
                          onChanged: (v) => setState(() {
                            _department = v!;
                            _changed = true;
                          }),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Update Status',
                            border: OutlineInputBorder(),
                          ),
                          value: _status,
                          items: kStatusOptions
                              .map(
                                (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s),
                            ),
                          )
                              .toList(),
                          onChanged: (v) => setState(() {
                            _status = v!;
                            _changed = true;
                          }),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Admin Resolution Remark (visible to citizen):',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _adminRemarkCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText:
                            'Enter resolution/update to be shown to citizen',
                          ),
                          onChanged: (_) => setState(() => _changed = true),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _saving ? null : _save,
                            icon: const Icon(Icons.save),
                            label: Text(
                              _saving
                                  ? 'Saving...'
                                  : 'Save & Notify Citizen',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // INTERNAL DEPARTMENT REPLIES (DEMO ONLY)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Department Replies (Internal)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (_departmentReplies.isEmpty)
                          const Text('No internal replies yet.')
                        else
                          ..._departmentReplies.map(
                                (r) => ListTile(
                              leading: const Icon(Icons.forum),
                              title: Text(r),
                            ),
                          ),
                        const Divider(),
                        TextField(
                          controller: _deptReplyCtrl,
                          decoration: const InputDecoration(
                            hintText:
                            'Simulate new department reply (internal)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ElevatedButton(
                              onPressed: _simulateDeptReply,
                              child: const Text(
                                'Add Dept Reply (simulate)',
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'This is only for demo (not saved in MongoDB).',
                              ),
                            ),
                          ],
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
