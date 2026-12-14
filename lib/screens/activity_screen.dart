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
  List<Map<String, dynamic>> _loans = [];
  List<Map<String, dynamic>> _fines = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.currentUser != null) _load();
  }

  @override
  void didUpdateWidget(covariant ActivityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentUser?['id'] != oldWidget.currentUser?['id']) {
      if (widget.currentUser != null) _load();
      else setState(() => _loans = []);
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final isAdmin = widget.currentUser?['role'] == 'admin';
      final filters = isAdmin
          ? [
              {
                'type': 'in',
                'col': 'status',
                'val': ['pending', 'reserved', 'borrowed', 'overdue']
              }
            ]
          : [
              {'type': 'eq', 'col': 'member_id', 'val': widget.currentUser!['id']}
            ];

      final res = await Future.wait([
        widget.api.queryDb(
          table: 'borrow_records',
          columns: '*, books(id, name, uid, author), users(id, name, email)',
          filters: filters,
          order: [
            {'col': 'created_at', 'ascending': false}
          ],
          limit: 40,
        ),
        widget.api.queryDb(
          table: 'fines',
          columns: '*, users(name)',
          filters: isAdmin
              ? [
                  {'type': 'eq', 'col': 'paid', 'val': false}
                ]
              : [
                  {'type': 'eq', 'col': 'member_id', 'val': widget.currentUser!['id']},
                  {'type': 'eq', 'col': 'paid', 'val': false}
                ],
          order: [
            {'col': 'created_at', 'ascending': false}
          ],
          limit: 20,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _loans = (res[0]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _fines = (res[1]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runLoanAction(String action, String borrowId) async {
    try {
      final res = await widget.api.post('/api/borrows/action', {'action': action, 'borrow_id': borrowId});
      if (!mounted) return;
      if (res['error'] != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error']?['message']?.toString() ?? 'Failed')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: SoftsasiColors.mint, content: Text('Updated: $action')),
        );
        _load();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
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
                  'Track due dates, renew borrowed books, approve circulation requests, and settle fines live.',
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

    final isAdmin = widget.currentUser?['role'] == 'admin';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: SoftsasiColors.navy,
        title: Text(isAdmin ? 'Circulation Desk & Loans' : 'My Books & Fines', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: SoftsasiColors.coral))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_fines.isNotEmpty) ...[
                    Text('Unpaid Fines (${_fines.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SoftsasiColors.coral)),
                    const SizedBox(height: 8),
                    ..._fines.map((f) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.payments_outlined, color: SoftsasiColors.gold),
                            title: Text('৳${f['amount']} · ${(f['status'] ?? 'unpaid').toString().toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(f['description']?.toString() ?? f['users']?['name']?.toString() ?? 'Overdue charge', maxLines: 2),
                          ),
                        )),
                    const SizedBox(height: 18),
                  ],
                  Text(isAdmin ? 'Active Circulation Queue (${_loans.length})' : 'My Loans & Holds (${_loans.length})',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_loans.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No records found right now.', textAlign: TextAlign.center, style: TextStyle(color: SoftsasiColors.textMuted)),
                      ),
                    )
                  else
                    ..._loans.map((l) {
                      final book = l['books'] as Map<String, dynamic>?;
                      final member = l['users'] as Map<String, dynamic>?;
                      final status = l['status']?.toString() ?? '';
                      final due = (l['due_date']?.toString() ?? '').split('T').first;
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
                                      book?['name']?.toString() ?? 'Book',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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
                                children: [
                                  if (!isAdmin && status == 'borrowed')
                                    OutlinedButton(
                                      onPressed: () => _runLoanAction('renew', l['id'].toString()),
                                      child: const Text('Renew Loan'),
                                    ),
                                  if (isAdmin && status == 'pending')
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.mint, foregroundColor: Colors.white),
                                      onPressed: () => _runLoanAction('approve', l['id'].toString()),
                                      child: const Text('Approve Issue'),
                                    ),
                                  if (isAdmin && (status == 'borrowed' || status == 'overdue'))
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                                      onPressed: () => _runLoanAction('return', l['id'].toString()),
                                      child: const Text('Mark Returned'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
