import 'package:flutter/material.dart';
import '../../theme/cosmonet_colors.dart';
import '../../models/annotation.dart';

class AnnotationToolbar extends StatelessWidget {
  final AnnotationType? activeType;
  final Color activeColor;
  final ValueChanged<AnnotationType?> onTypeSelected;
  final ValueChanged<Color> onColorSelected;
  final VoidCallback onClose;
  const AnnotationToolbar({
    super.key,
    required this.activeType,
    required this.activeColor,
    required this.onTypeSelected,
    required this.onColorSelected,
    required this.onClose,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: CosmonetColors.bgElevated,
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            children: [
              for (final entry in <AnnotationType, (IconData, String)>{
                AnnotationType.highlight: (
                  Icons.highlight_outlined,
                  'Evidenzia un’area',
                ),
                AnnotationType.note: (Icons.edit_note, 'Aggiungi una nota'),
                AnnotationType.drawing: (Icons.gesture, 'Disegno libero'),
              }.entries)
                IconButton(
                  tooltip: entry.value.$2,
                  isSelected: activeType == entry.key,
                  onPressed: () => onTypeSelected(
                    activeType == entry.key ? null : entry.key,
                  ),
                  icon: Icon(entry.value.$1),
                ),
              for (final entry in <Color, String>{
                CosmonetColors.highlightYellow: 'Giallo',
                CosmonetColors.highlightGreen: 'Verde',
                CosmonetColors.highlightCyan: 'Ciano',
                CosmonetColors.highlightPink: 'Rosa',
              }.entries)
                IconButton(
                  tooltip: entry.value,
                  onPressed: () => onColorSelected(entry.key),
                  icon: Icon(
                    activeColor == entry.key
                        ? Icons.check_circle
                        : Icons.circle,
                    color: entry.key,
                  ),
                ),
              IconButton(
                tooltip: 'Chiudi strumenti',
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Text(
            activeType == AnnotationType.note
                ? 'Tocca la pagina per inserire una nota.'
                : activeType == null
                ? 'Scegli uno strumento o scorri il documento.'
                : 'Trascina sulla pagina. Le modifiche vengono salvate sul dispositivo.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: CosmonetColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}
