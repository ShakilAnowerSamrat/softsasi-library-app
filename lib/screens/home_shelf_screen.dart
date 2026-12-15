import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';
import '../widgets/book_cover.dart';
import 'book_detail_screen.dart';

class _SpineStyle {
  final Color bg;
  final Color accent;
  final double height;
  const _SpineStyle(this.bg, this.accent, this.height);
}

const Map<String, _SpineStyle> _spineStyles = {
  'SL-001': _SpineStyle(Color(0xFF7F1E22), Color(0xFFFFD6BA), 220),
  'SL-002': _SpineStyle(Color(0xFF123A4F), Color(0xFFA8F0EA), 232),
  'SL-022': _SpineStyle(Color(0xFF102438), Color(0xFF7DE2D1), 240),
  'SL-024': _SpineStyle(Color(0xFF1A313E), Color(0xFF9AD4F5), 228),
  'SL-027': _SpineStyle(Color(0xFF1B4332), Color(0xFFE8D08B), 218),
  'SL-036': _SpineStyle(Color(0xFF264E5E), Color(0xFFC8EEF5), 244),
  'SL-037': _SpineStyle(Color(0xFFB44B1E), Color(0xFFF7C97E), 222),
  'SL-038': _SpineStyle(Color(0xFF1D2944), Color(0xFFF4A261), 236),
  'SL-045': _SpineStyle(Color(0xFF9A1F28), Color(0xFFFFD9DC), 216),
  'SL-047': _SpineStyle(Color(0xFF284637), Color(0xFFE9D394), 234),
  'SL-053': _SpineStyle(Color(0xFF2F6544), Color(0xFFF7E7B4), 226),
  'SL-054': _SpineStyle(Color(0xFF244A73), Color(0xFFFCE38A), 214),
  'SL-057': _SpineStyle(Color(0xFF8D3B24), Color(0xFFF7D5B4), 230),
  'SL-065': _SpineStyle(Color(0xFF223346), Color(0xFFF4CE74), 224),
  'SL-078': _SpineStyle(Color(0xFF1F4D3D), Color(0xFFEBD99B), 228),
  'SL-085': _SpineStyle(Color(0xFF8A4824), Color(0xFFFBE0B8), 232),
  'SL-087': _SpineStyle(Color(0xFF15223D), Color(0xFF9AD4F5), 226),
};

class HomeShelfScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic>? currentUser;
  final void Function([String? initialQuery, String? initialShelfId]) onNavigateCatalog;
  final VoidCallback onNavigateSignIn;
  final VoidCallback onOpenNotifications;
  final int notificationCount;
  final VoidCallback onUpdated;

  const HomeShelfScreen({
    super.key,
    required this.api,
    required this.currentUser,
    required this.onNavigateCatalog,
    required this.onNavigateSignIn,
    required this.onOpenNotifications,
    required this.notificationCount,
    required this.onUpdated,
  });

  @override
  State<HomeShelfScreen> createState() => _HomeShelfScreenState();
}

class _HomeShelfScreenState extends State<HomeShelfScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _heroBooks = [];
  List<Map<String, dynamic>> _shelves = [];
  int _totalBooks = 0;
  int _totalMembers = 0;
  bool _loading = true;
  String? _expandedId;
  String _selectedCat = 'Everything';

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
        widget.api.queryDb(table: 'books', head: true, count: 'exact'),
        widget.api.queryDb(table: 'users', head: true, count: 'exact'),
      ]);
      if (!mounted) return;
      final list = (results[0]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final shelves = (results[1]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      setState(() {
        _heroBooks = list;
        _shelves = shelves;
        _totalBooks = (results[2]['count'] as num?)?.toInt() ?? list.length;
        _totalMembers = (results[3]['count'] as num?)?.toInt() ?? 0;
        if (list.isNotEmpty) {
          _expandedId = list[list.length > 2 ? 2 : 0]['id']?.toString();
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openPreviewSheet(Map<String, dynamic> book) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14110F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) {
        final avail = (book['available_copies'] as num?)?.toInt() ?? 0;
        final tot = (book['total_copies'] as num?)?.toInt() ?? 1;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 18),
              SizedBox(
                width: 150,
                height: 215,
                child: BookCoverImage(
                  coverUrl: book['cover_image']?.toString(),
                  title: book['name']?.toString() ?? '',
                  uid: book['uid']?.toString() ?? '',
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                book['name']?.toString() ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: SoftsasiColors.cream),
              ),
              const SizedBox(height: 4),
              Text(
                '${book['author'] ?? ''} · $avail/$tot available',
                style: const TextStyle(fontSize: 13, color: SoftsasiColors.gold, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Text(
                book['description']?.toString() ?? '',
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.white70, height: 1.45),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                  onPressed: () {
                    Navigator.pop(ctx);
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
                  },
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text(avail > 0 ? 'Borrow or Open Book' : 'Join Waitlist & Open'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final catCounts = <String, int>{};
    for (final b in _heroBooks) {
      final list = (b['categories'] as List?)?.cast<String>() ?? [];
      if (list.isNotEmpty) {
        catCounts[list.first] = (catCounts[list.first] ?? 0) + 1;
      }
    }
    final catNames = ['Everything', ...catCounts.keys];
    final visibleBooks = _selectedCat == 'Everything'
        ? _heroBooks
        : _heroBooks.where((b) => ((b['categories'] as List?)?.cast<String>().firstOrNull) == _selectedCat).toList();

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
                          const Color(0xFF140F0B).withValues(alpha: 0.72),
                          const Color(0xFF1A120C).withValues(alpha: 0.88),
                          const Color(0xFF120C08).withValues(alpha: 0.98),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      // Header bar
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
                            Row(
                              children: [
                                Stack(
                                  children: [
                                    IconButton(
                                      onPressed: widget.onOpenNotifications,
                                      icon: const Icon(Icons.notifications_none_rounded, color: SoftsasiColors.cream),
                                    ),
                                    if (widget.notificationCount > 0)
                                      Positioned(
                                        right: 9,
                                        top: 9,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(color: SoftsasiColors.coral, shape: BoxShape.circle),
                                        ),
                                      ),
                                  ],
                                ),
                                TextButton(
                                  onPressed: widget.currentUser == null ? widget.onNavigateSignIn : () => widget.onNavigateCatalog(),
                                  child: Text(
                                    widget.currentUser == null ? 'Sign In' : 'Catalog',
                                    style: const TextStyle(color: SoftsasiColors.gold, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Eyebrow pill + Serif Title (Strictly separated above bookshelf so zero overlap!)
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          'SOFTSASI LMS · $_totalBooks BOOKS LIVE',
                          style: const TextStyle(fontSize: 10, letterSpacing: 1.4, color: SoftsasiColors.gold, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Which next adventure\nwill you choose?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 28,
                            height: 1.15,
                            fontWeight: FontWeight.w600,
                            color: SoftsasiColors.cream,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 28),
                        child: Text(
                          'Tap any book spine to reveal its edition — tap open cover to read & borrow.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11.5, color: Colors.white70),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Interactive Bookshelf Row cleanly padded below text
                      SizedBox(
                        height: 258,
                        child: _loading
                            ? const Center(child: CircularProgressIndicator(color: SoftsasiColors.coral))
                            : ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: visibleBooks.length,
                                itemBuilder: (context, idx) {
                                  final book = visibleBooks[idx];
                                  final id = book['id'].toString();
                                  final uid = book['uid']?.toString() ?? 'SL-001';
                                  final style = _spineStyles[uid] ?? const _SpineStyle(Color(0xFF23324D), Color(0xFFF7C93B), 224);
                                  final isExp = _expandedId == id;
                                  final lastAuthor = (book['author']?.toString() ?? '').split(' ').last.toUpperCase();

                                  return Align(
                                    alignment: Alignment.bottomCenter,
                                    child: GestureDetector(
                                      onTap: () {
                                        if (isExp) {
                                          _openPreviewSheet(book);
                                        } else {
                                          setState(() => _expandedId = id);
                                        }
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 680),
                                        curve: Curves.easeOutCubic,
                                        width: isExp ? 168 : 44,
                                        height: isExp ? 246 : style.height,
                                        margin: const EdgeInsets.symmetric(horizontal: 3),
                                        decoration: BoxDecoration(
                                          color: style.bg,
                                          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                                          border: Border.all(
                                            color: isExp ? SoftsasiColors.gold : Colors.white24,
                                            width: isExp ? 2 : 0.8,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.7),
                                              blurRadius: isExp ? 16 : 8,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: isExp
                                            ? BookCoverImage(
                                                coverUrl: book['cover_image']?.toString(),
                                                title: book['name']?.toString() ?? '',
                                                uid: uid,
                                                borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                              )
                                            : Container(
                                                decoration: BoxDecoration(
                                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                                  gradient: LinearGradient(
                                                    begin: Alignment.centerLeft,
                                                    end: Alignment.centerRight,
                                                    colors: [
                                                      Colors.white.withValues(alpha: 0.16),
                                                      Colors.transparent,
                                                      Colors.black.withValues(alpha: 0.35),
                                                    ],
                                                  ),
                                                ),
                                                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                                child: Column(
                                                  children: [
                                                    Container(width: 18, height: 1.5, color: style.accent.withValues(alpha: 0.7)),
                                                    const SizedBox(height: 6),
                                                    Expanded(
                                                      child: RotatedBox(
                                                        quarterTurns: 3,
                                                        child: Center(
                                                          child: Text(
                                                            book['name']?.toString() ?? '',
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: const TextStyle(
                                                              fontFamily: 'serif',
                                                              color: SoftsasiColors.cream,
                                                              fontSize: 11,
                                                              fontWeight: FontWeight.w700,
                                                              letterSpacing: 0.6,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      lastAuthor,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(fontSize: 7.5, color: style.accent, fontWeight: FontWeight.bold),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),

                      // Walnut wooden shelf ledge
                      Container(
                        height: 18,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          border: Border(top: BorderSide(color: Color(0xFF946239), width: 1.2)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF633D22), Color(0xFF3E2311), Color(0xFF1F1108)],
                          ),
                        ),
                      ),

                      // Genre Filter Ribbon on dark wood floor
                      Container(
                        width: double.infinity,
                        color: const Color(0xFF1B110A),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: catNames.map((cat) {
                              final active = _selectedCat == cat;
                              return Padding(
                                padding: const EdgeInsets.only(right: 18),
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedCat = cat;
                                      _expandedId = null;
                                    });
                                  },
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        cat,
                                        style: TextStyle(
                                          fontFamily: 'serif',
                                          fontStyle: FontStyle.italic,
                                          fontSize: 13.5,
                                          fontWeight: active ? FontWeight.bold : FontWeight.normal,
                                          color: active ? SoftsasiColors.cream : Colors.white60,
                                        ),
                                      ),
                                      if (active)
                                        Container(
                                          margin: const EdgeInsets.only(top: 3),
                                          width: 24,
                                          height: 2,
                                          color: SoftsasiColors.coral,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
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
                // Quick Catalog Search Strip
                TextField(
                  controller: _searchCtrl,
                  onSubmitted: (v) => widget.onNavigateCatalog(v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search $_totalBooks+ books, authors, or UID...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward_rounded, color: SoftsasiColors.coral),
                      onPressed: () => widget.onNavigateCatalog(_searchCtrl.text.trim()),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Live Stats Pills
                Row(
                  children: [
                    Expanded(child: _kpiTile('Catalog Titles', '$_totalBooks+', SoftsasiColors.coral)),
                    const SizedBox(width: 10),
                    Expanded(child: _kpiTile('Shelves & Zones', '${_shelves.length}', SoftsasiColors.gold)),
                    const SizedBox(width: 10),
                    Expanded(child: _kpiTile('Members', '$_totalMembers+', SoftsasiColors.mint)),
                  ],
                ),
                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Portals & Workflows', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    TextButton(
                      onPressed: () => widget.onNavigateCatalog(),
                      child: const Text('Explore all', style: TextStyle(color: SoftsasiColors.coral)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _portalCard(
                  color: SoftsasiColors.coral,
                  fg: Colors.white,
                  icon: Icons.menu_book_rounded,
                  title: 'Smart Catalog ($_totalBooks Books)',
                  subtitle: 'Browse shelves, live copy availability, ISBN records & waitlist holds.',
                  onTap: () => widget.onNavigateCatalog(),
                ),
                const SizedBox(height: 12),
                _portalCard(
                  color: SoftsasiColors.lavender,
                  fg: SoftsasiColors.navy,
                  icon: Icons.schedule_rounded,
                  title: 'Holds, Renewals & Desk',
                  subtitle: 'One-tap renewal, active return alerts, ISBN intake & circulation desk.',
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
                            onTap: () => widget.onNavigateCatalog(null, s['id']?.toString()),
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

  Widget _kpiTile(String label, String val, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: SoftsasiColors.navySurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: accent)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: SoftsasiColors.textMuted)),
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
