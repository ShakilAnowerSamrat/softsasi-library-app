import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';

class ActivityScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic>? currentUser;
  final VoidCallback onNavigateSignIn;

  const ActivityScreen({
    super.key,
    required this.api,
    required this.currentUser,
    required this.onNavigateSignIn,
  });

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final TextEditingController _deskBookCtrl = TextEditingController();
  final TextEditingController _deskMemberCtrl = TextEditingController();

  List<Map<String, dynamic>> _loans = [];
  List<Map<String, dynamic>> _fines = [];
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _shelves = [];
  bool _loading = false;
  bool _busyAction = false;

  @override
  void initState() {
    super.initState();
    if (widget.currentUser != null) _load();
  }

  @override
  void didUpdateWidget(covariant ActivityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentUser?['id'] != oldWidget.currentUser?['id']) {
      if (widget.currentUser != null) {
        _load();
      } else {
        setState(() {
          _loans = [];
          _fines = [];
          _members = [];
        });
      }
    }
  }

  Future<void> _load() async {
    if (widget.currentUser == null) return;
    setState(() => _loading = true);
    try {
      final isStaff = LibraryApiClient.isStaffRole(widget.currentUser);
      final filters = isStaff
          ? null
          : [
              {'type': 'eq', 'col': 'member_id', 'val': widget.currentUser!['id']}
            ];

      final futures = <Future<Map<String, dynamic>>>[
        widget.api.queryDb(
          table: 'borrow_records',
          columns: '*, books(id, name, uid, author), users(id, name, email)',
          filters: filters,
          order: [
            {'col': 'created_at', 'ascending': false}
          ],
          limit: 60,
        ),
        widget.api.get('/api/fines'),
      ];

      if (isStaff) {
        futures.add(widget.api.queryDb(
          table: 'users',
          order: [
            {'col': 'created_at', 'ascending': false}
          ],
          limit: 80,
        ));
        futures.add(widget.api.queryDb(
          table: 'book_shelves',
          order: [
            {'col': 'name', 'ascending': true}
          ],
        ));
      }

      final res = await Future.wait(futures);
      if (!mounted) return;
      setState(() {
        _loans = (res[0]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _fines = (res[1]['fines'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        if (isStaff && res.length >= 4) {
          _members = (res[2]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
          _shelves = (res[3]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String msg, {bool ok = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: ok ? SoftsasiColors.mint : Colors.redAccent, content: Text(msg)),
    );
  }

  Future<void> _runLoanAction(String action, String recordId) async {
    setState(() => _busyAction = true);
    try {
      final res = await widget.api.post('/api/borrows/action', {'action': action, 'recordId': recordId});
      final err = LibraryApiClient.extractError(res);
      if (err != null) {
        _toast(err, ok: false);
      } else {
        _toast('Action "$action" completed');
        await _load();
      }
    } catch (e) {
      _toast('$e', ok: false);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _quickDesk(String action) async {
    final bq = _deskBookCtrl.text.trim();
    final mq = _deskMemberCtrl.text.trim();
    if (bq.isEmpty || (action == 'quick-issue' && mq.isEmpty)) {
      _toast('Enter Book UID/ISBN and Member email', ok: false);
      return;
    }
    setState(() => _busyAction = true);
    try {
      final res = await widget.api.post('/api/borrows/action', {
        'action': action,
        'bookQuery': bq,
        'memberQuery': mq,
      });
      final err = LibraryApiClient.extractError(res);
      if (err != null) {
        _toast(err, ok: false);
      } else {
        _deskBookCtrl.clear();
        if (action == 'quick-issue') _deskMemberCtrl.clear();
        _toast(action == 'quick-issue' ? 'Book issued successfully!' : 'Book returned cleanly!');
        await _load();
      }
    } catch (e) {
      _toast('$e', ok: false);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _handleFine(String fineId, {bool isAdmin = false}) async {
    setState(() => _busyAction = true);
    try {
      final res = await widget.api.post('/api/fines', {'fineId': fineId});
      final err = LibraryApiClient.extractError(res);
      if (err != null) {
        _toast(err, ok: false);
      } else {
        _toast(isAdmin ? 'Fine marked as paid' : 'Payment reported for librarian verification');
        await _load();
      }
    } catch (e) {
      _toast('$e', ok: false);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _sendOverdueReminders() async {
    setState(() => _busyAction = true);
    try {
      final res = await widget.api.post('/api/fines/remind', {});
      final err = LibraryApiClient.extractError(res);
      if (err != null) {
        _toast(err, ok: false);
      } else {
        _toast('Sent reminders to ${res['sent'] ?? 0} member(s)');
      }
    } catch (e) {
      _toast('$e', ok: false);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  void _openAddManagerDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedRole = 'manager';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: SoftsasiColors.navySurface,
          title: const Text('Add Manager / Staff'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name *')),
                const SizedBox(height: 10),
                TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email Address *')),
                const SizedBox(height: 10),
                TextField(controller: passwordCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Initial Password (min 8 chars) *')),
                const SizedBox(height: 10),
                TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone (optional)')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Assigned Role'),
                  dropdownColor: SoftsasiColors.navySurface,
                  items: const [
                    DropdownMenuItem(value: 'manager', child: Text('Manager (Operations Staff)')),
                    DropdownMenuItem(value: 'admin', child: Text('Master Admin (Full Access)')),
                    DropdownMenuItem(value: 'member', child: Text('Reader (Member)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDlgState(() => selectedRole = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final email = emailCtrl.text.trim();
                final pw = passwordCtrl.text;
                if (name.isEmpty || email.isEmpty || pw.length < 8) {
                  _toast('Name, valid email, and 8+ char password required', ok: false);
                  return;
                }
                Navigator.pop(ctx);
                setState(() => _busyAction = true);
                try {
                  final res = await widget.api.post('/api/admin/members', {
                    'name': name,
                    'email': email,
                    'password': pw,
                    'phone': phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                    'role': selectedRole,
                  });
                  final err = LibraryApiClient.extractError(res);
                  if (err != null) {
                    _toast(err, ok: false);
                  } else {
                    _toast('Created ${selectedRole.toUpperCase()} account: $email');
                    await _load();
                  }
                } catch (e) {
                  _toast('$e', ok: false);
                } finally {
                  if (mounted) setState(() => _busyAction = false);
                }
              },
              child: const Text('Create Account'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateMemberRole(String userId, String newRole) async {
    setState(() => _busyAction = true);
    try {
      final res = await widget.api.patch('/api/admin/members', {
        'userId': userId,
        'role': newRole,
      });
      final err = LibraryApiClient.extractError(res);
      if (err != null) {
        _toast(err, ok: false);
      } else {
        _toast('Updated role to ${newRole.toUpperCase()}');
        await _load();
      }
    } catch (e) {
      _toast('$e', ok: false);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  void _openAddShelfDialog() {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '150');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoftsasiColors.navySurface,
        title: const Text('Add Library Shelf'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Shelf Name *')),
            const SizedBox(height: 10),
            TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Floor & Row Location *')),
            const SizedBox(height: 10),
            TextField(controller: capCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Capacity')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty || locCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              await widget.api.queryDb(
                table: 'book_shelves',
                op: 'insert',
                values: {
                  'name': nameCtrl.text.trim(),
                  'location': locCtrl.text.trim(),
                  'capacity': int.tryParse(capCtrl.text.trim()) ?? 150,
                },
              );
              _toast('Shelf created');
              _load();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentUser == null) {
      return Scaffold(
        appBar: AppBar(backgroundColor: SoftsasiColors.navy, title: const Text('Workspace')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_open_rounded, size: 54, color: SoftsasiColors.gold),
                const SizedBox(height: 14),
                const Text('Sign in to view Loans, Desk & Fines', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Track due dates, renew borrowed books, approve circulation requests, manage members, and settle fines live.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SoftsasiColors.textMuted),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                  onPressed: widget.onNavigateSignIn,
                  child: const Text('Go to Sign In'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isStaff = LibraryApiClient.isStaffRole(widget.currentUser);
    final isMasterAdmin = LibraryApiClient.isAdminRole(widget.currentUser);
    if (isStaff) {
      return DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: SoftsasiColors.navy,
            title: Text(
              isMasterAdmin ? 'Admin Circulation & Portal' : 'Manager Circulation Desk',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            bottom: const TabBar(
              isScrollable: true,
              indicatorColor: SoftsasiColors.coral,
              labelColor: SoftsasiColors.cream,
              tabs: [
                Tab(text: 'Desk & Queue'),
                Tab(text: 'All Loans'),
                Tab(text: 'Fines & Alerts'),
                Tab(text: 'Members & Shelves'),
              ],
            ),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: SoftsasiColors.coral))
              : TabBarView(
                  children: [
                    _buildAdminDeskTab(),
                    _buildLoansListTab(isAdmin: true, onlyHistory: false),
                    _buildFinesTab(isAdmin: true),
                    _buildMembersShelvesTab(),
                  ],
                ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: SoftsasiColors.navy,
          title: const Text('My Books & Fines', style: TextStyle(fontWeight: FontWeight.w800)),
          bottom: const TabBar(
            indicatorColor: SoftsasiColors.coral,
            labelColor: SoftsasiColors.cream,
            tabs: [
              Tab(text: 'Active & Holds'),
              Tab(text: 'Fines'),
              Tab(text: 'History'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: SoftsasiColors.coral))
            : TabBarView(
                children: [
                  _buildLoansListTab(isAdmin: false, onlyHistory: false),
                  _buildFinesTab(isAdmin: false),
                  _buildLoansListTab(isAdmin: false, onlyHistory: true),
                ],
              ),
      ),
    );
  }

  Widget _buildAdminDeskTab() {
    final actionable = _loans.where((l) => ['pending', 'reserved', 'borrowed', 'overdue'].contains(l['status'])).toList();
    final pendingCnt = _loans.where((l) => l['status'] == 'pending').length;
    final overdueCnt = _loans.where((l) => l['status'] == 'overdue').length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: _statBox('Active Queue', '${actionable.length}', SoftsasiColors.coral)),
              const SizedBox(width: 8),
              Expanded(child: _statBox('Pending', '$pendingCnt', SoftsasiColors.gold)),
              const SizedBox(width: 8),
              Expanded(child: _statBox('Overdue', '$overdueCnt', Colors.redAccent)),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Walk-Up Circulation Desk', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 10),
                  TextField(controller: _deskBookCtrl, decoration: const InputDecoration(labelText: 'Book UID or ISBN (e.g. SL-001)')),
                  const SizedBox(height: 10),
                  TextField(controller: _deskMemberCtrl, decoration: const InputDecoration(labelText: 'Member Email (for Issue)')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.mint, foregroundColor: Colors.white),
                          onPressed: _busyAction ? null : () => _quickDesk('quick-issue'),
                          icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                          label: const Text('Issue Book'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                          onPressed: _busyAction ? null : () => _quickDesk('quick-return'),
                          icon: const Icon(Icons.assignment_return_rounded, size: 18),
                          label: const Text('Quick Return'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Pending Approvals & Active Loans', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...actionable.map((l) => _loanCard(l, isAdmin: true)),
        ],
      ),
    );
  }

  Widget _buildLoansListTab({required bool isAdmin, required bool onlyHistory}) {
    final items = onlyHistory
        ? _loans.where((l) => l['status'] == 'returned' || l['status'] == 'rejected').toList()
        : (isAdmin ? _loans : _loans.where((l) => l['status'] != 'returned' && l['status'] != 'rejected').toList());

    return RefreshIndicator(
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: const [
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No records found.', textAlign: TextAlign.center, style: TextStyle(color: SoftsasiColors.textMuted)),
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (_, idx) => _loanCard(items[idx], isAdmin: isAdmin),
            ),
    );
  }

  Widget _loanCard(Map<String, dynamic> l, {required bool isAdmin}) {
    final book = l['books'] as Map<String, dynamic>?;
    final member = l['users'] as Map<String, dynamic>?;
    final status = l['status']?.toString() ?? '';
    final due = (l['due_date']?.toString() ?? '').split('T').first;
    final id = l['id'].toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${book?['name'] ?? 'Book'} (${book?['uid'] ?? ''})',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: status == 'overdue'
                        ? Colors.redAccent.withValues(alpha: 0.2)
                        : status == 'borrowed'
                            ? SoftsasiColors.mint.withValues(alpha: 0.2)
                            : SoftsasiColors.gold.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: status == 'overdue'
                          ? Colors.redAccent
                          : status == 'borrowed'
                              ? SoftsasiColors.mint
                              : SoftsasiColors.gold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (isAdmin && member != null)
              Text('Member: ${member['name'] ?? member['email']}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
            Text('Due: $due', style: const TextStyle(fontSize: 12, color: SoftsasiColors.textMuted)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (!isAdmin && status == 'borrowed')
                  OutlinedButton(
                    onPressed: _busyAction ? null : () => _runLoanAction('renew', id),
                    child: const Text('Renew Loan'),
                  ),
                if (!isAdmin && (status == 'pending' || status == 'reserved'))
                  OutlinedButton(
                    onPressed: _busyAction ? null : () => _runLoanAction('cancel', id),
                    child: const Text('Cancel Request'),
                  ),
                if (isAdmin && status == 'pending') ...[
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.mint, foregroundColor: Colors.white),
                    onPressed: _busyAction ? null : () => _runLoanAction('approve', id),
                    child: const Text('Approve Issue'),
                  ),
                  OutlinedButton(
                    onPressed: _busyAction ? null : () => _runLoanAction('reject', id),
                    child: const Text('Reject'),
                  ),
                ],
                if (isAdmin && (status == 'borrowed' || status == 'overdue'))
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                    onPressed: _busyAction ? null : () => _runLoanAction('return', id),
                    child: const Text('Mark Returned'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinesTab({required bool isAdmin}) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(46)),
                onPressed: _busyAction ? null : _sendOverdueReminders,
                icon: const Icon(Icons.email_outlined),
                label: const Text('Send Email Overdue Reminders'),
              ),
            ),
          if (_fines.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No fines recorded.', textAlign: TextAlign.center, style: TextStyle(color: SoftsasiColors.textMuted)),
              ),
            )
          else
            ..._fines.map((f) {
              final paid = f['paid'] == true || f['status'] == 'paid';
              final reported = f['status'] == 'reported';
              final u = f['users'] as Map<String, dynamic>?;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('৳${f['amount']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SoftsasiColors.gold)),
                          Text(
                            (f['status'] ?? 'unpaid').toString().toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: paid ? SoftsasiColors.mint : (reported ? SoftsasiColors.gold : Colors.redAccent),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (isAdmin && u != null)
                        Text('Member: ${u['name'] ?? u['email']}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                      Text(f['description']?.toString() ?? 'Overdue fee', style: const TextStyle(fontSize: 12, color: SoftsasiColors.textMuted)),
                      if (!paid) ...[
                        const SizedBox(height: 10),
                        if (isAdmin)
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.mint, foregroundColor: Colors.white),
                            onPressed: _busyAction ? null : () => _handleFine(f['id'].toString(), isAdmin: true),
                            child: const Text('Confirm Paid'),
                          )
                        else if (!reported)
                          OutlinedButton(
                            onPressed: _busyAction ? null : () => _handleFine(f['id'].toString(), isAdmin: false),
                            child: const Text('Report Payment Paid'),
                          ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMembersShelvesTab() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Shelves (${_shelves.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: _openAddShelfDialog,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Shelf'),
              ),
            ],
          ),
          ..._shelves.map((s) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.shelves, color: SoftsasiColors.gold),
                  title: Text(s['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${s['location']} · Cap: ${s['capacity'] ?? 100}'),
                ),
              )),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Members (${_members.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              if (LibraryApiClient.isAdminRole(widget.currentUser))
                TextButton.icon(
                  onPressed: _busyAction ? null : _openAddManagerDialog,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('Add Manager'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ..._members.map((m) {
                final role = (m['role'] ?? 'member').toString();
                final isSelf = m['id']?.toString() == widget.currentUser?['id']?.toString();
                final isMasterAdmin = LibraryApiClient.isAdminRole(widget.currentUser);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: SoftsasiColors.navy,
                      backgroundImage: NetworkImage(LibraryApiClient.resolveMediaUrl(m['avatar_url']?.toString())),
                    ),
                    title: Text(m['name']?.toString() ?? 'Member', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(m['email']?.toString() ?? ''),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Chip(
                          label: Text(role.toUpperCase(), style: const TextStyle(fontSize: 10)),
                        ),
                        if (isMasterAdmin && !isSelf)
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert_rounded, size: 18),
                            onSelected: (nextRole) => _updateMemberRole(m['id'].toString(), nextRole),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'manager', child: Text('Set as Manager')),
                              PopupMenuItem(value: 'member', child: Text('Set as Reader')),
                              PopupMenuItem(value: 'admin', child: Text('Promote to Admin')),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              }),
        ],
      ),
    );
  }

  Widget _statBox(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SoftsasiColors.navySurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: const TextStyle(fontSize: 11, color: SoftsasiColors.textMuted)),
        ],
      ),
    );
  }
}
