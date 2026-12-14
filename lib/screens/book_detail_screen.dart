import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';
import '../widgets/book_cover.dart';

class BookDetailScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic> book;
  final Map<String, dynamic>? currentUser;
  final VoidCallback onUpdated;

  const BookDetailScreen({
    super.key,
    required this.api,
    required this.book,
    required this.currentUser,
    required this.onUpdated,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  bool _submitting = false;
  late Map<String, dynamic> _book;

  @override
  void initState() {
    super.initState();
    _book = Map<String, dynamic>.from(widget.book);
  }

  Future<void> _requestBorrowOrReserve() async {
    if (widget.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in first from the Sign In tab.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final avail = (_book['available_copies'] as num?)?.toInt() ?? 0;
      final res = await widget.api.post('/api/borrows/action', {
        'action': avail > 0 ? 'request' : 'reserve',
        'book_id': _book['id'],
      });
      if (!mounted) return;
      if (res['error'] != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error']?['message']?.toString() ?? 'Action failed')),
        );
      } else {
        widget.onUpdated();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: SoftsasiColors.mint,
            content: Text(avail > 0 ? 'Borrow request submitted!' : 'Joined reservation waitlist!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avail = (_book['available_copies'] as num?)?.toInt() ?? 0;
    final total = (_book['total_copies'] as num?)?.toInt() ?? 1;
    final categories = (_book['categories'] as List?)?.cast<String>() ?? [];
    final shelf = _book['book_shelves'] as Map<String, dynamic>?;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: SoftsasiColors.navy,
        title: Text(_book['name']?.toString() ?? 'Book Details', maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 190,
                height: 270,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, 12))],
                ),
                child: BookCoverImage(
                  coverUrl: _book['cover_image']?.toString(),
                  title: _book['name']?.toString() ?? '',
                  uid: _book['uid']?.toString() ?? '',
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: avail > 0
                      ? SoftsasiColors.mint.withValues(alpha: 0.16)
                      : SoftsasiColors.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  avail > 0 ? '$avail of $total copies available' : 'Out of stock · Waitlist open',
                  style: TextStyle(
                    color: avail > 0 ? SoftsasiColors.mint : SoftsasiColors.gold,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _book['name']?.toString() ?? '',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: SoftsasiColors.cream),
            ),
            const SizedBox(height: 4),
            Text(
              'By ${_book['author'] ?? 'Unknown'}',
              style: const TextStyle(fontSize: 15, color: SoftsasiColors.gold, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (categories.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories
                    .map((c) => Chip(
                          label: Text(c, style: const TextStyle(fontSize: 11)),
                          backgroundColor: SoftsasiColors.navySurface,
                        ))
                    .toList(),
              ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _metaRow('Catalog UID', _book['uid']?.toString() ?? '-'),
                    _metaRow('ISBN', _book['isbn']?.toString() ?? '-'),
                    _metaRow('Publisher', '${_book['publisher'] ?? 'Softsasi Press'} (${_book['published_year'] ?? '-'})'),
                    _metaRow('Shelf Location', shelf != null ? '${shelf['name']} · ${shelf['location']}' : 'Main Stack'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _book['description']?.toString() ?? 'Available inside the Softsasi Library catalog.',
              style: const TextStyle(fontSize: 14, height: 1.55, color: Colors.white70),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SoftsasiColors.coral,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                ),
                onPressed: _submitting ? null : _requestBorrowOrReserve,
                icon: _submitting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.menu_book_rounded),
                label: Text(
                  avail > 0 ? 'Request Book Checkout' : 'Join Waitlist Hold',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: SoftsasiColors.textMuted)),
          Flexible(
            child: Text(val, textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: SoftsasiColors.cream)),
          ),
        ],
      ),
    );
  }
}
