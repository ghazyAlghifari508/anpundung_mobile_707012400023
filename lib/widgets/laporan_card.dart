import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/laporan_model.dart';
import 'anpundung_widgets.dart';

/// Kartu ringkasan satu laporan pungli beserta badge kategori & lampiran bukti.
class LaporanCard extends StatelessWidget {
  final LaporanModel laporan;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const LaporanCard({
    super.key,
    required this.laporan,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final firstImageBukti = laporan.buktiList
        .where((b) => b.isImage && b.resolvedFileUrl != null)
        .firstOrNull;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatusBadge(status: laporan.statusTindakan),
                  Text(
                    laporan.tanggal,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.subtitleColor(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (firstImageBukti != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        firstImageBukti.resolvedFileUrl!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 64,
                          height: 64,
                          color: AppTheme.softBlue,
                          child: const Icon(Icons.image_not_supported_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          laporan.judul,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.headingColor(context),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          laporan.deskripsi,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.subtitleColor(context),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      laporan.alamat,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.subtitleColor(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppTheme.softTint(context),
                    avatar: Icon(
                      Icons.category_outlined,
                      size: 15,
                      color: AppTheme.headingColor(context),
                    ),
                    label: Text(
                      laporan.namaKategori,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.headingColor(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    avatar: Icon(
                      Icons.attach_file_rounded,
                      size: 15,
                      color: AppTheme.subtitleColor(context),
                    ),
                    label: Text(
                      '${laporan.buktiList.length} Bukti',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.subtitleColor(context),
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Detail'),
                  ),
                  if (onEdit != null)
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                  if (onDelete != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.danger,
                      ),
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
