import 'package:flutter/material.dart';
import '../../theme/cosmonet_colors.dart';

class SearchBarOverlay extends StatefulWidget {
  final ValueChanged<String> onSearch;
  final VoidCallback onClose, onNext, onPrevious;
  final int currentMatch, totalMatches;
  final bool searching;
  final String message;
  const SearchBarOverlay({
    super.key,
    required this.onSearch,
    required this.onClose,
    required this.onNext,
    required this.onPrevious,
    this.currentMatch = 0,
    this.totalMatches = 0,
    this.searching = false,
    this.message = '',
  });
  @override
  State<SearchBarOverlay> createState() => _SearchBarOverlayState();
}

class _SearchBarOverlayState extends State<SearchBarOverlay> {
  final _input = TextEditingController();
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: CosmonetColors.bgSecondary,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _input,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Cerca nel PDF',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Chiudi ricerca',
                icon: const Icon(Icons.close),
                onPressed: widget.onClose,
              ),
            ),
            onChanged: widget.onSearch,
            onSubmitted: (_) {
              if (widget.totalMatches > 0) widget.onNext();
            },
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.searching
                      ? 'Ricerca in corso…'
                      : '${widget.currentMatch} / ${widget.totalMatches} risultati',
                ),
              ),
              IconButton(
                tooltip: 'Risultato precedente',
                onPressed: widget.totalMatches > 0 ? widget.onPrevious : null,
                icon: const Icon(Icons.keyboard_arrow_up),
              ),
              IconButton(
                tooltip: 'Risultato successivo',
                onPressed: widget.totalMatches > 0 ? widget.onNext : null,
                icon: const Icon(Icons.keyboard_arrow_down),
              ),
            ],
          ),
          if (widget.searching) const LinearProgressIndicator(),
          if (widget.message.isNotEmpty)
            Text(widget.message, style: const TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );
}
