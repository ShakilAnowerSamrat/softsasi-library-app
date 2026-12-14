import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';
import 'book_detail_screen.dart';

class AssistantScreen extends StatefulWidget {
  final LibraryApiClient api;
  final Map<String, dynamic>? currentUser;
  final VoidCallback onUpdated;

  const AssistantScreen({
    super.key,
    required this.api,
    required this.currentUser,
    required this.onUpdated,
  });

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      'role': 'assistant',
      'content':
          "Hi! I'm the Softsasi Library Assistant. Ask me for book recommendations with direct catalog links, shelf locations, or borrowing & fine rules.",
    }
  ];
  bool _sending = false;

  static const _quickPrompts = [
    'Recommend AI & Machine Learning books',
    'Show popular Fiction & Classic books available',
    'What are the borrowing & overdue fine rules?',
    'Check my active loans & due dates',
  ];

  Future<void> _send([String? override]) async {
    final txt = (override ?? _ctrl.text).trim();
    if (txt.isEmpty || _sending) return;
    if (override == null) _ctrl.clear();

    setState(() {
      _messages.add({'role': 'user', 'content': txt});
      _sending = true;
    });

    try {
      final res = await widget.api.post('/api/chat', {'messages': _messages});
      if (!mounted) return;
      final reply = res['message']?.toString() ?? 'Could not reach assistant right now.';
      setState(() {
        _messages.add({'role': 'assistant', 'content': reply});
        _sending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add({'role': 'assistant', 'content': 'Connection issue: $e'});
        _sending = false;
      });
    }
  }

  Future<void> _openBookLink(String routePath) async {
    final m = RegExp(r'^/catalog/([a-fA-F0-9-]+)$').firstMatch(routePath);
    if (m == null) return;
    final bookId = m.group(1)!;
    try {
      final res = await widget.api.queryDb(
        table: 'books',
        columns: '*, book_shelves(*)',
        filters: [
          {'type': 'eq', 'col': 'id', 'val': bookId}
        ],
        single: true,
      );
      if (!mounted || res['data'] is! Map<String, dynamic>) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BookDetailScreen(
            api: widget.api,
            book: res['data'] as Map<String, dynamic>,
            currentUser: widget.currentUser,
            onUpdated: widget.onUpdated,
          ),
        ),
      );
    } catch (_) {}
  }

  TextSpan _buildRichSpan(String text) {
    final regex = RegExp(r'(\[[^\]]+\]\(\/[^\s)]+\)|\*\*[^*]+\*\*)');
    final spans = <InlineSpan>[];
    int cursor = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final tok = match.group(0)!;
      final linkMatch = RegExp(r'^\[([^\]]+)\]\((\/[^\s)]+)\)$').firstMatch(tok);
      final boldMatch = RegExp(r'^\*\*([^*]+)\*\*$').firstMatch(tok);
      if (linkMatch != null) {
        final label = linkMatch.group(1)!;
        final route = linkMatch.group(2)!;
        spans.add(
          TextSpan(
            text: label,
            style: const TextStyle(
              color: SoftsasiColors.gold,
              fontWeight: FontWeight.bold,
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()..onTap = () => _openBookLink(route),
          ),
        );
      } else if (boldMatch != null) {
        spans.add(TextSpan(text: boldMatch.group(1)!, style: const TextStyle(fontWeight: FontWeight.bold)));
      }
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return TextSpan(style: const TextStyle(fontSize: 14, height: 1.45, color: SoftsasiColors.cream), children: spans);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: SoftsasiColors.navy,
        title: const Text('Softsasi Library AI', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_messages.length <= 1 ? 1 : 0),
              itemBuilder: (context, idx) {
                if (idx == _messages.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _quickPrompts
                          .map((q) => ActionChip(
                                label: Text(q, style: const TextStyle(fontSize: 12)),
                                onPressed: () => _send(q),
                              ))
                          .toList(),
                    ),
                  );
                }
                final m = _messages[idx];
                final isUser = m['role'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(13),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                    decoration: BoxDecoration(
                      color: isUser ? SoftsasiColors.coral : SoftsasiColors.navySurface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: isUser
                        ? Text(m['content'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500))
                        : RichText(text: _buildRichSpan(m['content'] ?? '')),
                  ),
                );
              },
            ),
          ),
          if (_sending) const LinearProgressIndicator(color: SoftsasiColors.coral),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(hintText: 'Ask for books or library help...'),
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton.small(
                  backgroundColor: SoftsasiColors.coral,
                  onPressed: _sending ? null : () => _send(),
                  child: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
