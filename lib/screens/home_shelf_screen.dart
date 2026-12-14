import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';
import '../widgets/book_cover.dart';
import 'book_detail_screen.dart';

class HomeShelfScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic>? currentUser;
  final VoidCallback onNavigateCatalog;
  final VoidCallback onNavigateSignIn;
  final VoidCallback onUpdated;

  const HomeShelfScreen({
    super.key,
    required this.api,
    required this.currentUser,
    required this.onNavigateCatalog,
    required this.onNavigateSignIn,
    required this.onUpdated,
  });

  @override
  State<HomeShelfScreen> createState() => _HomeShelfScreenState();
}

class _HomeShelfScreenState extends State<HomeShelfScreen> {
  List<Map<String, dynamic>> _heroBooks = [];
  List<Map<String, dynamic>> _shelves = [];
  bool _loading = true;
  String? _expandedId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        widget.api.queryDb(
          table: 'books',
          columns: '*, book_shelves(*)',
          filters: [
            {'type': 'ilike', 'col': 'cover_image', 'val': '/images/hero/%'}
          ],
          order: [
            {'col': 'uid', 'ascending': true}
          ],
          limit: 14,
        ),
        widget.api.queryDb(
          table: 'book_shelves',
          order: [
            {'col': 'name', 'ascending': true}
          ],
        ),
      ]);
      if (!mounted) return;
      final list = (results[0]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final shelves = (results[1]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      setState(() {
        _heroBooks = list;
        _shelves = shelves;
        if (list.isNotEmpty) {
          _expandedId = list[list.length > 2 ? 2 : 0]['id']?.toString();
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset('assets/images/library_bg.webp', fit: BoxFit.cover),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF120E0B).withValues(alpha: 0.72),
                          const Color(0xFF1B110A).withValues(alpha: 0.94),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Image.asset('assets/images/softsasi_logo.png', width: 28, height: 28),
                                const SizedBox(width: 8),
                                const Text(
                                  'Softsasi Library',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SoftsasiColors.cream),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: widget.currentUser == null ? widget.onNavigateSignIn : widget.onNavigateCatalog,
                              child: Text(
                                widget.currentUser == null ? 'Sign In' : 'Catalog',
                                style: const TextStyle(color: SoftsasiColors.gold, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Text(
                          'SOFTSASI LIBRARY MANAGEMENT SYSTEM',
                          style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: SoftsasiColors.gold, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Which next adventure\nwill you choose?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30,
                            height: 1.12,
                            fontWeight: FontWeight.w700,
                            color: SoftsasiColors.cream,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 230,
                        child: _loading
                            ? const Center(child: CircularProgressIndicator(color: SoftsasiColors.coral))
                            : ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: _heroBooks.length,
                                itemBuilder: (context, idx) {
                                  final book = _heroBooks[idx];
                                  final id = book['id'].toString();
                                  final isExp = _expandedId == id;
                                  return GestureDetector(
                                    onTap: () {
                                      if (isExp) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => BookDetailScreen(
                                              api: widget.api,
                                              book: book,
                                              currentUser: widget.currentUser,
                                              onUpdated: () {
                                                _loadData();
                                                widget.onUpdated();
                                              },
                                            ),
                                          ),
                                        );
                                      } else {
                                        setState(() => _expandedId = id);
                                      }
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 800),
                                      curve: Curves.easeInOutCubic,
                                      width: isExp ? 155 : 44,
                                      margin: const EdgeInsets.symmetric(horizontal: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF23324D),
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                        border: Border.all(
                                          color: isExp ? SoftsasiColors.gold : Colors.white24,
                                          width: isExp ? 2 : 1,
                                        ),
                                        boxShadow: [
                                          BoxShadow(color: Colors.black.withValues(alpha: 0.6), blurRadius: 10, offset: const Offset(0, 6)),
                                        ],
                                      ),
                                      child: isExp
                                          ? BookCoverImage(
                                              coverUrl: book['cover_image']?.toString(),
                                              title: book['name']?.toString() ?? '',
                                              uid: book['uid']?.toString() ?? '',
                                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                            )
                                          : RotatedBox(
                                              quarterTurns: 3,
                                              child: Center(
                                                child: Text(
                                                  book['name']?.toString() ?? '',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(color: SoftsasiColors.cream, fontSize: 11, fontWeight: FontWeight.w700),
                                                ),
                                              ),
                                            ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      // Walnut ledge
                      Container(
                        height: 16,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF633D22), Color(0xFF231309)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Portals & Workflows', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    TextButton(
                      onPressed: widget.onNavigateCatalog,
                      child: const Text('Explore all', style: TextStyle(color: SoftsasiColors.coral)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _portalCard(
                  color: SoftsasiColors.coral,
                  fg: Colors.white,
                  icon: Icons.menu_book_rounded,
                  title: 'Smart Catalog (100+ Books)',
                  subtitle: 'Browse shelves, live copy availability, ISBN records & waitlist holds.',
                  onTap: widget.onNavigateCatalog,
                ),
                const SizedBox(height: 12),
                _portalCard(
                  color: SoftsasiColors.lavender,
                  fg: SoftsasiColors.navy,
                  icon: Icons.schedule_rounded,
                  title: 'Holds, Loans & Fines',
                  subtitle: 'One-tap renewal, active return alerts & rapid desk circulation.',
                  onTap: widget.onNavigateSignIn,
                ),
                const SizedBox(height: 20),
                const Text('Library Shelves', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _shelves
                      .map((s) => InkWell(
                            onTap: widget.onNavigateCatalog,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: (MediaQuery.of(context).size.width - 42) / 2,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: SoftsasiColors.navySurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s['name']?.toString() ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    s['location']?.toString() ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11, color: SoftsasiColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _portalCard({
    required Color color,
    required Color fg,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
        child: Row(
          children: [
            Icon(icon, color: fg, size: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: fg),
          ],
        ),
      ),
    );
  }
}
