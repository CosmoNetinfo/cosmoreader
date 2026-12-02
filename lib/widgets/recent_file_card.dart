import 'package:flutter/material.dart';
import '../models/recent_file.dart';
import '../theme/cosmonet_colors.dart';
import '../theme/text_styles.dart';

class RecentFileCard extends StatelessWidget {
  final RecentFile file;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const RecentFileCard(
      {super.key,
      required this.file,
      required this.onTap,
      required this.onDelete});

  String get _opened {
    final diff = DateTime.now().difference(file.lastOpened);
    if (diff.inMinutes < 1) return 'Appena aperto';
    if (diff.inHours < 1) return '${diff.inMinutes} min fa';
    if (diff.inDays < 1) return '${diff.inHours} ore fa';
    if (diff.inDays == 1) return 'Ieri';
    return '${file.lastOpened.day.toString().padLeft(2, '0')}/${file.lastOpened.month.toString().padLeft(2, '0')}/${file.lastOpened.year}';
  }

  @override
  Widget build(BuildContext context) => Material(
        color: CosmonetColors.bgSecondary,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: CosmonetColors.divider)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onTap,
            child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                                color: CosmonetColors.bgSurface,
                                borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.description_outlined,
                                color: CosmonetColors.accentCyan, size: 26)),
                        const Spacer(),
                        PopupMenuButton<String>(
                            tooltip: 'Azioni per ${file.name}',
                            onSelected: (_) => onDelete(),
                            itemBuilder: (_) => [
                                  const PopupMenuItem(
                                      value: 'remove',
                                      child: Text('Rimuovi dai recenti'))
                                ]),
                      ]),
                      const SizedBox(height: 18),
                      Tooltip(
                          message: file.path,
                          child: Text(file.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: CosmonetTextStyles.bodyLarge
                                  .copyWith(fontWeight: FontWeight.w600))),
                      const SizedBox(height: 6),
                      Text('PDF · ${file.fileSize.toStringAsFixed(1)} MB',
                          style: CosmonetTextStyles.labelSmall),
                      const SizedBox(height: 24),
                      LinearProgressIndicator(
                          value: file.progress.clamp(0, 1),
                          minHeight: 4,
                          borderRadius: BorderRadius.circular(4),
                          backgroundColor: CosmonetColors.bgSurface,
                          color: CosmonetColors.accentBlue),
                      const SizedBox(height: 10),
                      Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 16,
                          runSpacing: 4,
                          children: [
                            Text(
                                file.totalPages > 0
                                    ? 'Pagina ${file.currentPage} di ${file.totalPages}'
                                    : 'Da iniziare',
                                style: CosmonetTextStyles.labelSmall),
                            Text(_opened, style: CosmonetTextStyles.labelSmall),
                          ]),
                    ]))),
      );
}
