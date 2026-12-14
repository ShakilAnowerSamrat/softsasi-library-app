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

  @override
  void initState() {
    super.initState();
    _refreshUser();
  }

  Future<void> _refreshUser() async {
    final u = await widget.api.getCurrentUser();
    if (mounted) setState(() => _currentUser = u);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeShelfScreen(
        api: widget.api,
        currentUser: _currentUser,
        onNavigateCatalog: () => setState(() => _tabIndex = 1),
        onNavigateSignIn: () => setState(() => _tabIndex = 4),
        onUpdated: _refreshUser,
      ),
      CatalogScreen(
        api: widget.api,
        currentUser: _currentUser,
        onUpdated: _refreshUser,
      ),
      ActivityScreen(
        api: widget.api,
        currentUser: _currentUser,
        onNavigateSignIn: () => setState(() => _tabIndex = 4),
      ),
      AssistantScreen(
        api: widget.api,
        currentUser: _currentUser,
        onUpdated: _refreshUser,
      ),
      AccountScreen(
        api: widget.api,
        currentUser: _currentUser,
        onUserChanged: (u) => setState(() => _currentUser = u),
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
            label: _currentUser?['role'] == 'admin' ? 'Desk' : 'My Books',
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
