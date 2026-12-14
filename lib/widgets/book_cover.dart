import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/api_client.dart';
import '../theme/softsasi_theme.dart';

class BookCoverImage extends StatelessWidget {
  final String? coverUrl;
  final String title;
  final String uid;
  final BorderRadius borderRadius;

  const BookCoverImage({
    super.key,
    required this.coverUrl,
    required this.title,
    required this.uid,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  @override
  Widget build(BuildContext context) {
    final resolved = coverUrl != null && coverUrl!.trim().isNotEmpty
        ? LibraryApiClient.resolveMediaUrl(coverUrl)
        : null;

    if (resolved == null) {
      return _fallback();
    }

    if (resolved.contains('/api/cover') || resolved.endsWith('.svg')) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: SvgPicture.network(
          resolved,
          fit: BoxFit.cover,
          placeholderBuilder: (_) => _fallback(),
        ),
      );
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.network(
        resolved,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF213B5E), Color(0xFF0D162B)],
        ),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            uid,
            style: const TextStyle(
              color: SoftsasiColors.gold,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: SoftsasiColors.cream,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
