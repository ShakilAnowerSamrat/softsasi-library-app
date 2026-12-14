import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';
import '../widgets/book_cover.dart';
import 'book_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic>? currentUser;
  final VoidCallback onUpdated;

  const CatalogScreen({
    super.key,
    required this.api,
    required this.currentUser,
    required this.onUpdated,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  List<Map<String, dynamic>> _books = [];
  String _query = '';
  String _selectedCat = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await widget.api.queryDb(
        table: 'books',
        columns: '*, book_shelves(*)',
        order: [
          {'col': 'name', 'ascending': true}
        ],
      );
      if (!mounted) return;
      setState(() {
        _books = (res['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = <String>{'All'};
    for (final b in _books) {
      final list = (b['categories'] as List?)?.cast<String>() ?? [];
      if (list.isNotEmpty) cats.add(list.first);
    }

    final filtered = _books.where((b) {
      final q = _query.trim().toLowerCase();
      final matchQ = q.isEmpty ||
          (b['name']?.toString().toLowerCase().contains(q) ?? false) ||
          (b['author']?.toString().toLowerCase().contains(q) ?? false) ||
          (b['uid']?.toString().toLowerCase().contains(q) ?? false);
      final matchCat = _selectedCat == 'All' || ((b['categories'] as List?)?.contains(_selectedCat) ?? false);
      return matchQ && matchCat;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: SoftsasiColors.navy,
        title: Text('Catalog (${filtered.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search title, author, or UID...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: cats
                  .map((c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c, style: const TextStyle(fontSize: 12)),
                          selected: _selectedCat == c,
                          selectedColor: SoftsasiColors.coral,
                          onSelected: (_) => setState(() => _selectedCat = c),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: SoftsasiColors.coral))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.62,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, idx) {
                        final book = filtered[idx];
                        final avail = (book['available_copies'] as num?)?.toInt() ?? 0;
                        return InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookDetailScreen(
                                api: widget.api,
                                book: book,
                                currentUser: widget.currentUser,
                                onUpdated: () {
                                  _load();
                                  widget.onUpdated();
                                },
                              ),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: SoftsasiColors.navySurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white10),
                            ),
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      BookCoverImage(
                                        coverUrl: book['cover_image']?.toString(),
                                        title: book['name']?.toString() ?? '',
                                        uid: book['uid']?.toString() ?? '',
                                      ),
                                      Positioned(
                                        top: 6,
                                        right: 6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: avail > 0 ? SoftsasiColors.mint : SoftsasiColors.gold,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            avail > 0 ? '$avail avail' : 'Waitlist',
                                            style: TextStyle(
                                              color: avail > 0 ? Colors.white : SoftsasiColors.navy,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  book['name']?.toString() ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  book['author']?.toString() ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: SoftsasiColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
