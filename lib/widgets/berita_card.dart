import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/berita_model.dart';

/// Kartu artikel berita anti-pungli dengan gambar dan tombol simpan lokal.
class BeritaCard extends StatelessWidget {
  final BeritaModel berita;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const BeritaCard({
    super.key,
    required this.berita,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    final imgUrl = berita.resolvedImageUrl;
    final date = berita.publishedAt ?? berita.createdAt;
    final dateLabel = date != null
        ? '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'
        : 'Terbaru';

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imgUrl != null)
              SizedBox(
                height: 150,
                width: double.infinity,
                child: Image.network(
                  imgUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppTheme.softBlue,
                    child: const Icon(
                      Icons.newspaper_rounded,
                      size: 48,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.softBlue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          dateLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: isSaved ? 'Hapus dari tersimpan' : 'Simpan',
                        onPressed: onToggleSave,
                        icon: Icon(
                          isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_outline_rounded,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    berita.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.headingColor(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    berita.excerpt.isNotEmpty ? berita.excerpt : berita.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.subtitleColor(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
