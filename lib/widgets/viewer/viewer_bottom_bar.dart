import 'package:flutter/material.dart';
import '../../theme/cosmonet_colors.dart';
import '../../theme/text_styles.dart';

class ViewerBottomBar extends StatelessWidget {
  final int currentPage, totalPages;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onThumbnails, onBookmarksList;
  const ViewerBottomBar(
      {super.key,
      required this.currentPage,
      required this.totalPages,
      required this.onPageChanged,
      required this.onThumbnails,
      required this.onBookmarksList});

  @override
  Widget build(BuildContext context) {
    final ready = totalPages > 0;
    final page = ready ? currentPage.clamp(1, totalPages) : 1;
    return Material(
        color: CosmonetColors.bgSecondary,
        child: SafeArea(
            top: false,
            child: Container(
              decoration: const BoxDecoration(
                  border:
                      Border(top: BorderSide(color: CosmonetColors.divider))),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: LayoutBuilder(
                  builder: (context, constraints) =>
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        if (constraints.maxWidth < 600) _slider(page),
                        Row(children: [
                          IconButton(
                              onPressed: ready ? onThumbnails : null,
                              tooltip: 'Anteprime delle pagine',
                              icon: const Icon(Icons.grid_view_outlined)),
                          IconButton(
                              onPressed: ready ? onBookmarksList : null,
                              tooltip: 'Segnalibri',
                              icon: const Icon(Icons.bookmarks_outlined)),
                          if (constraints.maxWidth >= 600)
                            Expanded(child: _slider(page))
                          else
                            const Spacer(),
                          IconButton(
                              onPressed: ready && page > 1
                                  ? () => onPageChanged(page - 1)
                                  : null,
                              tooltip: 'Pagina precedente',
                              icon: const Icon(Icons.chevron_left)),
                          Flexible(
                              child: Text(
                                  ready ? '$page / $totalPages' : '— / —',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: CosmonetTextStyles.codeStyle.copyWith(
                                      color: CosmonetColors.textPrimary))),
                          IconButton(
                              onPressed: ready && page < totalPages
                                  ? () => onPageChanged(page + 1)
                                  : null,
                              tooltip: 'Pagina successiva',
                              icon: const Icon(Icons.chevron_right)),
                        ]),
                      ])),
            )));
  }

  Widget _slider(int page) => Slider(
      value: totalPages > 0 ? page.toDouble() : 1,
      min: 1,
      max: totalPages > 1 ? totalPages.toDouble() : 1,
      label: 'Pagina $page',
      semanticFormatterCallback: (v) => 'Pagina ${v.round()} di $totalPages',
      onChanged: totalPages > 1 ? (v) => onPageChanged(v.round()) : null);
}
