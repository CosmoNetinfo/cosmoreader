import 'package:flutter/material.dart';
import '../../theme/cosmonet_colors.dart';
import '../../theme/text_styles.dart';

class ViewerToolbar extends StatelessWidget {
  final String fileName;
  final VoidCallback? onPrint,
      onExport,
      onFullscreen,
      onViewMode,
      onManageAnnotations,
      onOpen;
  final VoidCallback onBack,
      onSearch,
      onBookmark,
      onAnnotations,
      onOutline,
      onInfo,
      onZoomIn,
      onZoomOut;
  const ViewerToolbar({
    super.key,
    required this.fileName,
    required this.onBack,
    required this.onSearch,
    required this.onBookmark,
    required this.onAnnotations,
    required this.onOutline,
    required this.onInfo,
    required this.onZoomIn,
    required this.onZoomOut,
    this.onPrint,
    this.onExport,
    this.onFullscreen,
    this.onViewMode,
    this.onManageAnnotations,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: CosmonetColors.bgSecondary,
    child: SafeArea(
      bottom: false,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: CosmonetColors.divider)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 700;
            final actions = <String, (String, IconData, VoidCallback)>{
              'zoomOut': ('Riduci zoom', Icons.remove, onZoomOut),
              'zoomIn': ('Aumenta zoom', Icons.add, onZoomIn),
              'bookmark': (
                'Aggiungi segnalibro',
                Icons.bookmark_add_outlined,
                onBookmark,
              ),
              'annotations': ('Annotazioni', Icons.edit_note, onAnnotations),
              'outline': (
                'Indice del documento',
                Icons.format_list_bulleted,
                onOutline,
              ),
              'info': ('Informazioni sul PDF', Icons.info_outline, onInfo),
              if (onOpen != null)
                'open': ('Apri un PDF', Icons.folder_open, onOpen!),
              if (onManageAnnotations != null)
                'marks': (
                  'Annotazioni salvate',
                  Icons.notes,
                  onManageAnnotations!,
                ),
              if (onViewMode != null)
                'layout': (
                  'Modalità di lettura',
                  Icons.view_agenda_outlined,
                  onViewMode!,
                ),
              if (onPrint != null)
                'print': ('Stampa', Icons.print_outlined, onPrint!),
              if (onExport != null)
                'export': ('Salva copia PDF', Icons.save_alt, onExport!),
              if (onFullscreen != null)
                'fullscreen': (
                  'Schermo intero',
                  Icons.fullscreen,
                  onFullscreen!,
                ),
            };
            return Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  tooltip: 'Torna alla biblioteca',
                  icon: const Icon(Icons.arrow_back),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Tooltip(
                    message: fileName,
                    child: Text(
                      fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CosmonetTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (!compact) ...[
                  IconButton(
                    onPressed: onZoomOut,
                    tooltip: 'Riduci zoom',
                    icon: const Icon(Icons.remove),
                  ),
                  IconButton(
                    onPressed: onZoomIn,
                    tooltip: 'Aumenta zoom',
                    icon: const Icon(Icons.add),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: onBookmark,
                    tooltip: 'Aggiungi segnalibro',
                    icon: const Icon(Icons.bookmark_add_outlined),
                  ),
                ],
                IconButton(
                  onPressed: onSearch,
                  tooltip: 'Cerca nel PDF',
                  icon: const Icon(Icons.search),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Altri strumenti',
                  onSelected: (key) => actions[key]!.$3(),
                  itemBuilder: (_) => actions.entries
                      .where(
                        (e) =>
                            compact ||
                            !['zoomOut', 'zoomIn', 'bookmark'].contains(e.key),
                      )
                      .map(
                        (e) => PopupMenuItem(
                          value: e.key,
                          child: Row(
                            children: [
                              Icon(e.value.$2, size: 20),
                              const SizedBox(width: 12),
                              Flexible(child: Text(e.value.$1)),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
