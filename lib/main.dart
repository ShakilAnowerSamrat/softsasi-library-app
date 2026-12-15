import 'package:flutter/material.dart';
import 'services/api_client.dart';
import 'theme/softsasi_theme.dart';
import 'screens/home_shelf_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/activity_screen.dart';
import 'screens/assistant_screen.dart';
import 'screens/account_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = LibraryApiClient();
  await api.loadSession();
  runApp(SoftsasiLibraryApp(api: api));
}

class SoftsasiLibraryApp extends StatelessWidget {
  final LibraryApiClient api;
  const SoftsasiLibraryApp({super.key, required this.api});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Softsasi Library',
      debugShowCheckedModeBanner: false,
      theme: buildSoftsasiTheme(),
      home: MainShell(api: api),
    );
  }
}

class MainShell extends StatefulWidget {
  final LibraryApiClient api;
  const MainShell({super.key, required this.api});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  Map<String, dynamic>? _currentUser;
  List<Map<String, dynamic>> _notifications = [];
  String? _catalogQuery;
  String? _catalogShelfId;

  @override
  void initState() {
    super.initState();
    _refreshUserAndNotifs();
  }

  Future<void> _refreshUserAndNotifs() async {
    final u = await widget.api.getCurrentUser();
    List<Map<String, dynamic>> notifs = [];
    try {
      final nRes = await widget.api.get('/api/notifications');
      notifs = (nRes['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (_) {}
    if (mounted) {
      setState(() {
        _currentUser = u;
        _notifications = notifs;
      });
    }
  }

  void _openNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: SoftsasiColors.navySurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notifications (${_notifications.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (_notifications.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text("You're all caught up.", style: TextStyle(color: SoftsasiColors.textMuted))),
              )
            else
              ..._notifications.take(6).map((n) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      n['severity'] == 'danger' ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                      color: n['severity'] == 'danger' ? Colors.redAccent : SoftsasiColors.gold,
                    ),
                    title: Text(n['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text(n['message']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: SoftsasiColors.textMuted)),
                  )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeShelfScreen(
        api: widget.api,
        currentUser: _currentUser,
        onNavigateCatalog: ([String? q, String? shelfId]) => setState(() {
          _catalogQuery = q;
          _catalogShelfId = shelfId;
          _tabIndex = 1;
        }),
        onNavigateSignIn: () => setState(() => _tabIndex = 4),
        onOpenNotifications: _openNotificationsSheet,
        notificationCount: _notifications.length,
        onUpdated: _refreshUserAndNotifs,
      ),
      CatalogScreen(
        api: widget.api,
        currentUser: _currentUser,
        initialQuery: _catalogQuery,
        initialShelfId: _catalogShelfId,
        onUpdated: _refreshUserAndNotifs,
      ),
      ActivityScreen(
        api: widget.api,
        currentUser: _currentUser,
        onNavigateSignIn: () => setState(() => _tabIndex = 4),
      ),
      AssistantScreen(
        api: widget.api,
        currentUser: _currentUser,
        onUpdated: _refreshUserAndNotifs,
      ),
      AccountScreen(
        api: widget.api,
        currentUser: _currentUser,
        onUserChanged: (u) {
          setState(() => _currentUser = u);
          _refreshUserAndNotifs();
        },
        onOpenNotifications: _openNotificationsSheet,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: SoftsasiColors.navy,
        indicatorColor: SoftsasiColors.coral.withValues(alpha: 0.2),
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: SoftsasiColors.coral), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded, color: SoftsasiColors.coral), label: 'Catalog'),
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard_rounded, color: SoftsasiColors.coral),
            label: LibraryApiClient.isStaffRole(_currentUser) ? 'Desk' : 'My Books',
          ),
          const NavigationDestination(icon: Icon(Icons.smart_toy_outlined), selectedIcon: Icon(Icons.smart_toy_rounded, color: SoftsasiColors.coral), label: 'AI'),
          NavigationDestination(
            icon: Icon(_currentUser == null ? Icons.login_rounded : Icons.person_outline_rounded),
            selectedIcon: Icon(_currentUser == null ? Icons.login_rounded : Icons.person_rounded, color: SoftsasiColors.gold),
            label: _currentUser == null ? 'Sign In' : 'Account',
          ),
        ],
      ),
    );
  }
}
