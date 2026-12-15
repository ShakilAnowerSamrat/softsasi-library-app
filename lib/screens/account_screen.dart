import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';

class AccountScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic>? currentUser;
  final ValueChanged<Map<String, dynamic>?> onUserChanged;
  final VoidCallback onOpenNotifications;

  const AccountScreen({
    super.key,
    required this.api,
    required this.currentUser,
    required this.onUserChanged,
    required this.onOpenNotifications,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _regNameCtrl = TextEditingController();
  final _regPhoneCtrl = TextEditingController();

  final _profileNameCtrl = TextEditingController();
  final _profilePhoneCtrl = TextEditingController();
  final _profileAvatarCtrl = TextEditingController();

  bool _isSignUpMode = false;
  bool _loading = false;
  bool _savingProfile = false;

  @override
  void initState() {
    super.initState();
    _syncProfileFields();
  }

  @override
  void didUpdateWidget(covariant AccountScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentUser?['id'] != oldWidget.currentUser?['id'] ||
        widget.currentUser?['name'] != oldWidget.currentUser?['name']) {
      _syncProfileFields();
    }
  }

  void _syncProfileFields() {
    final u = widget.currentUser;
    if (u != null) {
      _profileNameCtrl.text = u['name']?.toString() ?? '';
      _profilePhoneCtrl.text = u['phone']?.toString() ?? '';
      _profileAvatarCtrl.text = u['avatar_url']?.toString() ?? '/images/default-avatar.webp';
    }
  }

  void _toast(String msg, {bool ok = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: ok ? SoftsasiColors.mint : Colors.redAccent, content: Text(msg)),
    );
  }

  Future<void> _signIn(String email, String password) async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.post('/api/auth/login', {'email': email.trim(), 'password': password});
      final err = LibraryApiClient.extractError(res);
      if (err != null) {
        _toast(err, ok: false);
      } else {
        final u = await widget.api.getCurrentUser();
        widget.onUserChanged(u);
      }
    } catch (e) {
      _toast('Error: $e', ok: false);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signUp() async {
    if (_regNameCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty || _passCtrl.text.length < 6) {
      _toast('Name, valid email, and 6+ char password required', ok: false);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await widget.api.post('/api/auth/register', {
        'email': _emailCtrl.text.trim(),
        'password': _passCtrl.text,
        'options': {
          'data': {
            'name': _regNameCtrl.text.trim(),
            'phone': _regPhoneCtrl.text.trim().isEmpty ? null : _regPhoneCtrl.text.trim(),
          }
        },
      });
      final err = LibraryApiClient.extractError(res);
      if (err != null) {
        _toast(err, ok: false);
      } else {
        final u = await widget.api.getCurrentUser();
        widget.onUserChanged(u);
        _toast('Account created & signed in!');
      }
    } catch (e) {
      _toast('Error: $e', ok: false);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    final user = widget.currentUser;
    if (user == null) return;
    setState(() => _savingProfile = true);
    try {
      final finalAvatar = _profileAvatarCtrl.text.trim().isEmpty
          ? '/images/default-avatar.webp'
          : _profileAvatarCtrl.text.trim();
      final res = await widget.api.queryDb(
        table: 'users',
        op: 'update',
        filters: [
          {'type': 'eq', 'col': 'id', 'val': user['id']}
        ],
        values: {
          'name': _profileNameCtrl.text.trim(),
          'phone': _profilePhoneCtrl.text.trim(),
          'avatar_url': finalAvatar,
        },
      );
      final err = LibraryApiClient.extractError(res);
      if (err != null) {
        _toast(err, ok: false);
      } else {
        final updated = await widget.api.getCurrentUser();
        widget.onUserChanged(updated);
        _toast('Profile saved!');
      }
    } catch (e) {
      _toast('$e', ok: false);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  void _openChangePasswordDialog() {
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoftsasiColors.navySurface,
        title: const Text('Change Account Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: curCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Current Password')),
            const SizedBox(height: 10),
            TextField(controller: newCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'New Password (8+ chars)')),
            const SizedBox(height: 10),
            TextField(controller: confCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm Password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
            onPressed: () async {
              if (newCtrl.text.length < 8 || newCtrl.text != confCtrl.text) {
                _toast('Passwords must match and be at least 8 characters', ok: false);
                return;
              }
              Navigator.pop(ctx);
              final res = await widget.api.post('/api/auth/change-password', {
                'currentPassword': curCtrl.text,
                'newPassword': newCtrl.text,
              });
              final err = LibraryApiClient.extractError(res);
              _toast(err ?? 'Password changed successfully!', ok: err == null);
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
  }

  void _openForgotPasswordDialog() {
    final mailCtrl = TextEditingController(text: _emailCtrl.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoftsasiColors.navySurface,
        title: const Text('Reset Password'),
        content: TextField(controller: mailCtrl, decoration: const InputDecoration(labelText: 'Account Email')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await widget.api.post('/api/auth/forgot-password', {'email': mailCtrl.text.trim()});
              final err = LibraryApiClient.extractError(res);
              _toast(err ?? 'If an account exists, a reset email was sent!', ok: err == null);
            },
            child: const Text('Send Link'),
          ),
        ],
      ),
    );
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
      final avatar = LibraryApiClient.resolveMediaUrl(_profileAvatarCtrl.text);
      return Scaffold(
        appBar: AppBar(
          backgroundColor: SoftsasiColors.navy,
          title: const Text('Account Settings', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(onPressed: widget.onOpenNotifications, icon: const Icon(Icons.notifications_none_rounded)),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                    const SizedBox(height: 16),
                    TextField(controller: _profileNameCtrl, decoration: const InputDecoration(labelText: 'Display Name')),
                    const SizedBox(height: 10),
                    TextField(controller: _profilePhoneCtrl, decoration: const InputDecoration(labelText: 'Contact Number')),
                    const SizedBox(height: 10),
                    TextField(controller: _profileAvatarCtrl, decoration: const InputDecoration(labelText: 'Avatar URL')),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                            onPressed: _savingProfile ? null : _saveProfile,
                            icon: const Icon(Icons.save_rounded, size: 18),
                            label: Text(_savingProfile ? 'Saving...' : 'Save Changes'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () {
                            setState(() => _profileAvatarCtrl.text = '/images/default-avatar.webp');
                          },
                          child: const Text('Default Art'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Security & Tools', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _openChangePasswordDialog,
                        icon: const Icon(Icons.lock_outline_rounded),
                        label: const Text('Change Password'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri.parse('https://library.softsasi.com/dashboard'), mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('Open Full Web Portal'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                        ),
                        onPressed: _loading ? null : _signOut,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(backgroundColor: SoftsasiColors.navy, title: Text(_isSignUpMode ? 'Create Account' : 'Sign In')),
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
                            child: const Text('Admin', overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _loading ? null : () => _signIn('demo.manager@softsasi.com', 'DemoManager@2026'),
                            child: const Text('Manager', overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _loading ? null : () => _signIn('demo.member@softsasi.com', 'DemoUser@2026'),
                            child: const Text('Reader', overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Sign In')),
                    selected: !_isSignUpMode,
                    selectedColor: SoftsasiColors.coral,
                    onSelected: (_) => setState(() => _isSignUpMode = false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Create Account')),
                    selected: _isSignUpMode,
                    selectedColor: SoftsasiColors.coral,
                    onSelected: (_) => setState(() => _isSignUpMode = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isSignUpMode) ...[
              TextField(controller: _regNameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
              const SizedBox(height: 12),
              TextField(controller: _regPhoneCtrl, decoration: const InputDecoration(labelText: 'Phone (optional)')),
              const SizedBox(height: 12),
            ],
            TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
            if (!_isSignUpMode)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _openForgotPasswordDialog,
                  child: const Text('Forgot Password?', style: TextStyle(color: SoftsasiColors.gold, fontSize: 12)),
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                onPressed: _loading ? null : (_isSignUpMode ? _signUp : () => _signIn(_emailCtrl.text, _passCtrl.text)),
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(_isSignUpMode ? 'Create Account' : 'Sign In', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
