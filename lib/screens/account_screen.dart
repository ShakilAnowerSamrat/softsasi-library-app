import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';

class AccountScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic>? currentUser;
  final ValueChanged<Map<String, dynamic>?> onUserChanged;

  const AccountScreen({
    super.key,
    required this.api,
    required this.currentUser,
    required this.onUserChanged,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _signIn(String email, String password) async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.post('/api/auth/login', {'email': email.trim(), 'password': password});
      if (!mounted) return;
      if (res['error'] != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error']?['message']?.toString() ?? 'Sign in failed')),
        );
      } else {
        final u = await widget.api.getCurrentUser();
        widget.onUserChanged(u);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _loading = true);
    await widget.api.signOut();
    if (!mounted) return;
    widget.onUserChanged(null);
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.currentUser;

    if (user != null) {
      final avatar = LibraryApiClient.resolveMediaUrl(user['avatar_url']?.toString());
      return Scaffold(
        appBar: AppBar(backgroundColor: SoftsasiColors.navy, title: const Text('Account Settings')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.network(
                        avatar,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset('assets/images/default_avatar.webp', width: 72, height: 72, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user['name']?.toString() ?? 'Member',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SoftsasiColors.cream),
                          ),
                          const SizedBox(height: 2),
                          Text(user['email']?.toString() ?? '', style: const TextStyle(color: SoftsasiColors.textMuted, fontSize: 13)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: SoftsasiColors.coral.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                            child: Text(
                              (user['role'] ?? 'member').toString().toUpperCase(),
                              style: const TextStyle(color: SoftsasiColors.coral, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _loading ? null : _signOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(backgroundColor: SoftsasiColors.navy, title: const Text('Sign In')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Softsasi Library Portal', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Sign in to borrow books, renew loans, and access the circulation desk.', style: TextStyle(color: SoftsasiColors.textMuted)),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('INSTANT DEMO LOGIN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: SoftsasiColors.coral, letterSpacing: 1.2)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _loading ? null : () => _signIn('demo.admin@softsasi.com', 'DemoAdmin@2026'),
                            child: const Text('Demo Admin'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _loading ? null : () => _signIn('demo.member@softsasi.com', 'DemoUser@2026'),
                            child: const Text('Demo User'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                onPressed: _loading ? null : () => _signIn(_emailCtrl.text, _passCtrl.text),
                child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Sign In', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
