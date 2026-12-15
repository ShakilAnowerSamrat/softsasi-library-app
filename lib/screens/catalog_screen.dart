import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';
import '../widgets/book_cover.dart';
import 'book_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic>? currentUser;
  final String? initialQuery;
  final String? initialShelfId;
  final VoidCallback onUpdated;

  const CatalogScreen({
    super.key,
    required this.api,
    required this.currentUser,
    this.initialQuery,
    this.initialShelfId,
    required this.onUpdated,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _books = [];
  List<Map<String, dynamic>> _shelves = [];
  String _query = '';
  String _selectedCat = 'All';
  String _selectedShelfId = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) {
      _query = widget.initialQuery!;
      _searchCtrl.text = widget.initialQuery!;
    }
    if (widget.initialShelfId != null) {
      _selectedShelfId = widget.initialShelfId!;
    }
    _load();
  }

  @override
  void didUpdateWidget(covariant CatalogScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery && widget.initialQuery != null) {
      _query = widget.initialQuery!;
      _searchCtrl.text = widget.initialQuery!;
    }
    if (widget.initialShelfId != oldWidget.initialShelfId && widget.initialShelfId != null) {
      _selectedShelfId = widget.initialShelfId!;
    }
  }

  Future<void> _load() async {
    try {
      final res = await Future.wait([
        widget.api.queryDb(
          table: 'books',
          columns: '*, book_shelves(*)',
          order: [
            {'col': 'name', 'ascending': true}
          ],
        ),
        widget.api.queryDb(
          table: 'book_shelves',
          order: [
            {'col': 'name', 'ascending': true}
          ],
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _books = (res[0]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _shelves = (res[1]['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openAddBookModal() {
    final isbnCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final authorCtrl = TextEditingController();
    final uidCtrl = TextEditingController(text: 'SL-${101 + _books.length}');
    final copiesCtrl = TextEditingController(text: '4');
    final catCtrl = TextEditingController(text: 'Technology');
    final descCtrl = TextEditingController();
    String? shelfId = _shelves.isNotEmpty ? _shelves.first['id']?.toString() : null;
    bool busy = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: SoftsasiColors.navySurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Add New Library Book', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(controller: isbnCtrl, decoration: const InputDecoration(labelText: 'ISBN (optional lookup)')),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.gold, foregroundColor: SoftsasiColors.navy),
                      onPressed: busy
                          ? null
                          : () async {
                              final isbn = isbnCtrl.text.trim();
                              if (isbn.isEmpty) return;
                              setModalState(() => busy = true);
                              try {
                                final info = await widget.api.get('/api/admin/isbn?isbn=${Uri.encodeComponent(isbn)}');
                                final d = info['book'] ?? info;
                                setModalState(() {
                                  if (d['title'] != null) titleCtrl.text = d['title'].toString();
                                  if (d['author'] != null) authorCtrl.text = d['author'].toString();
                                  if (d['description'] != null) descCtrl.text = d['description'].toString();
                                });
                              } catch (_) {}
                              setModalState(() => busy = false);
                            },
                      child: const Text('Lookup'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: uidCtrl, decoration: const InputDecoration(labelText: 'Catalog UID *')),
                const SizedBox(height: 10),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Book Title *')),
                const SizedBox(height: 10),
                TextField(controller: authorCtrl, decoration: const InputDecoration(labelText: 'Author *')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: copiesCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Copies'))),
                  ],
                ),
                const SizedBox(height: 10),
                if (_shelves.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: shelfId,
                    dropdownColor: SoftsasiColors.navy,
                    decoration: const InputDecoration(labelText: 'Shelf'),
                    items: _shelves
                        .map((s) => DropdownMenuItem(value: s['id'].toString(), child: Text(s['name']?.toString() ?? '')))
                        .toList(),
                    onChanged: (v) => setModalState(() => shelfId = v),
                  ),
                const SizedBox(height: 10),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Synopsis')),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: SoftsasiColors.coral, foregroundColor: Colors.white),
                    onPressed: busy
                        ? null
                        : () async {
                            if (titleCtrl.text.trim().isEmpty || authorCtrl.text.trim().isEmpty || uidCtrl.text.trim().isEmpty) return;
                            setModalState(() => busy = true);
                            final copies = int.tryParse(copiesCtrl.text.trim()) ?? 1;
                            final res = await widget.api.post('/api/admin/books', {
                              'uid': uidCtrl.text.trim(),
                              'name': titleCtrl.text.trim(),
                              'author': authorCtrl.text.trim(),
                              'isbn': isbnCtrl.text.trim().isEmpty ? null : isbnCtrl.text.trim(),
                              'categories': [catCtrl.text.trim().isEmpty ? 'General' : catCtrl.text.trim()],
                              'shelf_id': shelfId,
                              'total_copies': copies,
                              'available_copies': copies,
                              'description': descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                              'cover_image': '/api/cover?uid=${Uri.encodeComponent(uidCtrl.text.trim())}&title=${Uri.encodeComponent(titleCtrl.text.trim())}&author=${Uri.encodeComponent(authorCtrl.text.trim())}',
                            });
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            final err = LibraryApiClient.extractError(res);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: err != null ? Colors.redAccent : SoftsasiColors.mint,
                                content: Text(err ?? 'Book added to catalog!'),
                              ),
                            );
                            _load();
                            widget.onUpdated();
                          },
                    child: Text(busy ? 'Saving...' : 'Save Book to Catalog', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
      final matchShelf = _selectedShelfId.isEmpty || b['shelf_id']?.toString() == _selectedShelfId;
      return matchQ && matchCat && matchShelf;
    }).toList();

    final isStaff = LibraryApiClient.isStaffRole(widget.currentUser);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: SoftsasiColors.navy,
        title: Text('Catalog (${filtered.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (_selectedShelfId.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _selectedShelfId = ''),
              child: const Text('Clear Shelf', style: TextStyle(color: SoftsasiColors.gold)),
            ),
        ],
      ),
      floatingActionButton: isStaff
          ? FloatingActionButton.extended(
              backgroundColor: SoftsasiColors.coral,
              foregroundColor: Colors.white,
              onPressed: _openAddBookModal,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Book'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search title, author, or UID...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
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
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: SoftsasiColors.coral))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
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
