import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:printing/printing.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';
import '../models/recent_file.dart';
import '../models/bookmark.dart';
import '../models/annotation.dart';
import '../services/recent_files_service.dart';
import '../services/reading_state_service.dart';
import '../services/bookmark_service.dart';
import '../services/search_service.dart';
import '../services/annotation_service.dart';
import '../services/pdf_export_service.dart';
import '../widgets/viewer/viewer_toolbar.dart';
import '../widgets/viewer/viewer_bottom_bar.dart';
import '../widgets/viewer/search_bar_overlay.dart';
import '../widgets/viewer/annotation_toolbar.dart';
import '../widgets/viewer/annotation_canvas.dart';
import '../widgets/viewer/bookmarks_panel.dart';
import '../widgets/viewer/thumbnail_drawer.dart';
import '../widgets/viewer/document_outline.dart';
import '../widgets/viewer/document_info_sheet.dart';
import '../theme/cosmonet_colors.dart';
import '../utils/shortcut_intents.dart';
import '../utils/reader_layout.dart';

class PdfViewerScreen extends StatefulWidget {
  final String filePath;
  const PdfViewerScreen({super.key, required this.filePath});
  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen>
    with WidgetsBindingObserver {
  final _controller = PdfViewerController();
  final _recent = RecentFilesService();
  final _reading = ReadingStateService();
  final _bookmarks = BookmarkService();
  final _annotationService = AnnotationService();
  final _key = GlobalKey<ScaffoldState>();
  PdfDocument? _document;
  List<Annotation> _annotations = [];
  List<SearchResult> _matches = [];
  int _current = 1, _total = 0, _match = 0, _searchSession = 0;
  bool _ready = false, _showUI = true, _searching = false, _searchOpen = false;
  bool _annotating = false,
      _busy = false,
      _fullScreen = false,
      _wakeLock = false;
  String _mode = 'continuous', _searchMessage = '';
  AnnotationType? _tool = AnnotationType.highlight;
  Color _color = CosmonetColors.highlightYellow;
  Timer? _searchTimer;
  Future<void> _progressQueue = Future.value();
  bool get _desktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _loaded(
    PdfDocument document,
    PdfViewerController controller,
  ) async {
    if (_ready) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await _reading.getLastPage(widget.filePath);
      final annotations = await _annotationService.getAnnotationsForFile(
        widget.filePath,
      );
      if (!mounted) return;
      setState(() {
        _document = document;
        _total = document.pages.length;
        _annotations = annotations;
        _mode = prefs.getString('pref_view_mode') ?? 'continuous';
        _wakeLock = prefs.getBool('pref_wake_lock') ?? false;
        _ready = true;
      });
      controller.invalidate();
      await _setWakeLock(_wakeLock);
      await _recent.addFile(
        RecentFile(
          path: widget.filePath,
          name: p.basename(widget.filePath),
          totalPages: _total,
          currentPage: 1,
          lastOpened: DateTime.now(),
          fileSize: await File(widget.filePath).length() / (1024 * 1024),
        ),
      );
      if (!mounted || _total == 0) return;
      var page = 1;
      if ((prefs.getBool('pref_auto_resume') ?? true) && (saved ?? 1) > 1) {
        final resume = saved!.clamp(1, _total);
        final confirm =
            !(prefs.getBool('pref_show_resume_dialog') ?? true) ||
            await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Riprendi lettura'),
                    content: Text('Vuoi riprendere da pagina $resume?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Dall’inizio'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Riprendi'),
                      ),
                    ],
                  ),
                ) ==
                true;
        if (confirm) page = resume;
      }
      if (!mounted) return;
      await controller.goToPage(pageNumber: page);
      _saveProgress(page);
    } catch (e) {
      _message('Impossibile inizializzare la lettura: $e');
    }
  }

  void _saveProgress(int page) {
    if (!_ready || !mounted) return;
    setState(() => _current = page);
    // Serialize writes so rapid page changes cannot restore older progress.
    _progressQueue = _progressQueue
        .then((_) async {
          await _reading.saveLastPage(widget.filePath, page);
          final files = await _recent.getRecentFiles();
          final old = files.where((f) => f.path == widget.filePath).firstOrNull;
          if (old == null) return;
          await _recent.addFile(
            RecentFile(
              path: old.path,
              name: old.name,
              totalPages: old.totalPages,
              currentPage: page,
              lastOpened: DateTime.now(),
              fileSize: old.fileSize,
            ),
          );
        })
        .catchError((Object error) {
          _message('Impossibile salvare la posizione di lettura.');
        });
  }

  Future<void> _setWakeLock(bool enabled) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } catch (_) {
      _message('Impossibile modificare il blocco dello schermo.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _setWakeLock(state == AppLifecycleState.resumed && _wakeLock);
  }

  void _openSearch() {
    if (!_ready) return;
    setState(() {
      _searchOpen = true;
      _annotating = false;
      _showUI = true;
    });
  }

  void _closeSearch() {
    _searchTimer?.cancel();
    ++_searchSession;
    setState(() {
      _searchOpen = false;
      _matches = [];
      _searching = false;
      _searchMessage = '';
    });
    if (_controller.isReady) _controller.invalidate();
  }

  void _search(String query) {
    _searchTimer?.cancel();
    final session = ++_searchSession;
    setState(() {
      _matches = [];
      _match = 0;
      _searchMessage = '';
      _searching = query.trim().isNotEmpty;
    });
    _controller.invalidate();
    if (query.trim().isEmpty) return;
    _searchTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final matches = await SearchService().searchInDocument(
          widget.filePath,
          query,
          cancelled: () => !mounted || session != _searchSession,
        );
        if (!mounted || session != _searchSession) return;
        setState(() {
          _matches = matches;
          _searching = false;
          _searchMessage = matches.isEmpty
              ? 'Nessun risultato. I PDF scansionati richiedono un livello di testo.'
              : '';
        });
        _controller.invalidate();
        if (matches.isNotEmpty) _goToMatch(0);
      } catch (_) {
        if (mounted && session == _searchSession) {
          setState(() {
            _searching = false;
            _searchMessage = 'Ricerca non riuscita. Riprova.';
          });
        }
      }
    });
  }

  void _goToMatch(int index) {
    if (_matches.isEmpty) return;
    setState(() => _match = (index + _matches.length) % _matches.length);
    final result = _matches[_match];
    _controller.goToRectInsidePage(
      pageNumber: result.pageIndex,
      rect: result.rect,
    );
    _controller.invalidate();
  }

  void _paintMatches(Canvas canvas, Rect rect, PdfPage page) {
    for (var i = 0; i < _matches.length; i++) {
      final m = _matches[i];
      if (m.pageIndex != page.pageNumber) continue;
      canvas.drawRect(
        m.rect
            .toRect(page: page, scaledPageSize: rect.size)
            .translate(rect.left, rect.top),
        Paint()
          ..color = (i == _match ? Colors.orange : Colors.yellow).withValues(
            alpha: .45,
          ),
      );
    }
  }

  Future<String?> _noteText([String initial = '']) async {
    return showDialog<String>(
      context: context,
      builder: (_) => _NoteEditor(initial: initial),
    );
  }

  Future<void> _createAnnotation(int page, Map<String, dynamic> data) async {
    final type = _tool;
    if (type == null) return;
    final color = _color.toARGB32().toRadixString(16).padLeft(8, '0');
    if (type == AnnotationType.note) {
      final text = await _noteText();
      if (text == null) return;
      data['text'] = text;
    }
    try {
      await _annotationService.addAnnotation(
        Annotation(
          filePath: widget.filePath,
          pageNumber: page,
          type: type,
          data: data,
          colorHex: color,
          createdAt: DateTime.now(),
        ),
      );
      await _reloadAnnotations();
    } catch (_) {
      _message('Impossibile salvare l’annotazione.');
    }
  }

  Future<void> _reloadAnnotations() async {
    final annotations = await _annotationService.getAnnotationsForFile(
      widget.filePath,
    );
    if (mounted) setState(() => _annotations = annotations);
  }

  Future<void> _editNote(Annotation note) async {
    final text = await _noteText(note.data['text'] as String);
    if (text == null) return;
    try {
      await _annotationService.updateAnnotation(
        Annotation(
          id: note.id,
          filePath: note.filePath,
          pageNumber: note.pageNumber,
          type: note.type,
          data: {...note.data, 'text': text},
          colorHex: note.colorHex,
          createdAt: note.createdAt,
        ),
      );
      await _reloadAnnotations();
    } catch (_) {
      _message('Impossibile aggiornare la nota.');
    }
  }

  Future<void> _manageAnnotations() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .65,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Annotazioni salvate'),
                ),
                Expanded(
                  child: _annotations.isEmpty
                      ? const Center(child: Text('Nessuna annotazione'))
                      : ListView.builder(
                          itemCount: _annotations.length,
                          itemBuilder: (_, i) {
                            final a = _annotations[i];
                            return ListTile(
                              title: Text(
                                a.type == AnnotationType.note
                                    ? a.data['text'] as String
                                    : a.type == AnnotationType.highlight
                                    ? 'Evidenziazione'
                                    : 'Disegno libero',
                              ),
                              subtitle: Text('Pagina ${a.pageNumber}'),
                              onTap: () {
                                Navigator.pop(context);
                                _controller.goToPage(pageNumber: a.pageNumber);
                              },
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (a.type == AnnotationType.note)
                                    IconButton(
                                      tooltip: 'Modifica nota',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () async {
                                        await _editNote(a);
                                        if (context.mounted) update(() {});
                                      },
                                    ),
                                  IconButton(
                                    tooltip: 'Elimina annotazione',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () async {
                                      try {
                                        await _annotationService
                                            .deleteAnnotation(a.id!);
                                        await _reloadAnnotations();
                                        if (context.mounted) update(() {});
                                      } catch (_) {
                                        _message(
                                          'Impossibile eliminare l’annotazione.',
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _bookmark() async {
    if (!_ready) return;
    try {
      if (!await _bookmarks.isPageBookmarked(widget.filePath, _current)) {
        await _bookmarks.addBookmark(
          Bookmark(
            filePath: widget.filePath,
            pageNumber: _current,
            note: 'Pagina $_current',
            createdAt: DateTime.now(),
          ),
        );
      }
      _message('Segnalibro salvato a pagina $_current');
    } catch (_) {
      _message('Impossibile salvare il segnalibro.');
    }
  }

  Future<void> _openFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    final path = result?.files.single.path;
    if (path == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PdfViewerScreen(filePath: path)),
    );
    if (mounted) await _setWakeLock(_wakeLock);
  }

  Future<void> _output({required bool print}) async {
    if (!_ready || _busy) return;
    setState(() => _busy = true);
    try {
      final bytes = _annotations.isEmpty
          ? await File(widget.filePath).readAsBytes()
          : await PdfExportService().export(_document!, List.of(_annotations));
      if (print) {
        await Printing.layoutPdf(
          name: p.basename(widget.filePath),
          onLayout: (_) async => bytes,
        );
      } else {
        final path = await FilePicker.platform.saveFile(
          dialogTitle: 'Salva copia PDF',
          fileName:
              '${p.basenameWithoutExtension(widget.filePath)}_annotato.pdf',
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          bytes: bytes,
        );
        if (path != null && _desktop) {
          if (p.equals(p.absolute(path), p.absolute(widget.filePath))) {
            throw StateError('Scegli un nome diverso dall’originale.');
          }
          await File(path).writeAsBytes(bytes, flush: true);
        }
        if (path != null) _message('Copia PDF salvata.');
      }
    } catch (e) {
      _message('Operazione non riuscita: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fullscreen([bool? enabled]) async {
    final next = enabled ?? !_fullScreen;
    try {
      if (_desktop) {
        await windowManager.setFullScreen(next);
      } else {
        await SystemChrome.setEnabledSystemUIMode(
          next ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
        );
      }
      if (mounted) {
        setState(() {
          _fullScreen = next;
          _showUI = !next;
        });
      }
    } catch (_) {
      _message('Schermo intero non disponibile.');
    }
  }

  void _escape() {
    if (_searchOpen) {
      _closeSearch();
    } else if (_annotating) {
      setState(() => _annotating = false);
    } else if (_fullScreen) {
      _fullscreen(false);
    } else {
      setState(() => _showUI = true);
    }
  }

  Future<void> _changeMode() async {
    final mode = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Modalità di lettura'),
        children: [
          for (final e in {
            'single': 'Pagina singola · orizzontale',
            'continuous': 'Scorrimento continuo',
            'double': 'Doppia pagina',
          }.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, e.key),
              child: Text(e.value),
            ),
        ],
      ),
    );
    if (mode == null || !mounted) return;
    setState(() => _mode = mode);
    await (await SharedPreferences.getInstance()).setString(
      'pref_view_mode',
      mode,
    );
    if (_controller.isReady) {
      _controller.invalidate();
      await _controller.goToPage(pageNumber: _current);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchTimer?.cancel();
    ++_searchSession;
    WakelockPlus.disable().catchError((Object _) {});
    if (_fullScreen) {
      if (_desktop) {
        windowManager.setFullScreen(false);
      } else {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Shortcuts(
    shortcuts: readerShortcuts,
    child: Actions(
      actions: {
        OpenFileIntent: CallbackAction<OpenFileIntent>(
          onInvoke: (_) {
            _openFile();
            return null;
          },
        ),
        SearchIntent: CallbackAction<SearchIntent>(
          onInvoke: (_) {
            _openSearch();
            return null;
          },
        ),
        PrintIntent: CallbackAction<PrintIntent>(
          onInvoke: (_) {
            _output(print: true);
            return null;
          },
        ),
        PresentationModeIntent: CallbackAction<PresentationModeIntent>(
          onInvoke: (_) {
            _fullscreen();
            return null;
          },
        ),
        EscapeIntent: CallbackAction<EscapeIntent>(
          onInvoke: (_) {
            _escape();
            return null;
          },
        ),
        BookmarkIntent: CallbackAction<BookmarkIntent>(
          onInvoke: (_) {
            _bookmark();
            return null;
          },
        ),
        NextPageIntent: CallbackAction<NextPageIntent>(
          onInvoke: (_) {
            if (_ready && _current < _total) {
              _controller.goToPage(pageNumber: _current + 1);
            }
            return null;
          },
        ),
        PrevPageIntent: CallbackAction<PrevPageIntent>(
          onInvoke: (_) {
            if (_ready && _current > 1) {
              _controller.goToPage(pageNumber: _current - 1);
            }
            return null;
          },
        ),
        FirstPageIntent: CallbackAction<FirstPageIntent>(
          onInvoke: (_) {
            if (_ready) _controller.goToPage(pageNumber: 1);
            return null;
          },
        ),
        LastPageIntent: CallbackAction<LastPageIntent>(
          onInvoke: (_) {
            if (_ready) _controller.goToPage(pageNumber: _total);
            return null;
          },
        ),
        ZoomInIntent: CallbackAction<ZoomInIntent>(
          onInvoke: (_) {
            if (_ready) _controller.zoomUp();
            return null;
          },
        ),
        ZoomOutIntent: CallbackAction<ZoomOutIntent>(
          onInvoke: (_) {
            if (_ready) _controller.zoomDown();
            return null;
          },
        ),
        ZoomResetIntent: CallbackAction<ZoomResetIntent>(
          onInvoke: (_) {
            if (_ready) _controller.goToPage(pageNumber: _current);
            return null;
          },
        ),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          key: _key,
          backgroundColor: CosmonetColors.bgPrimary,
          drawer: Drawer(
            child: DocumentOutline(
              document: _document,
              onPageSelected: (p) => _controller.goToPage(pageNumber: p),
            ),
          ),
          endDrawer: ThumbnailDrawer(
            filePath: widget.filePath,
            document: _document,
            currentPage: _current,
            onPageSelected: (p) => _controller.goToPage(pageNumber: p),
          ),
          body: Stack(
            children: [
              Column(
                children: [
                  if (_searchOpen)
                    SafeArea(
                      bottom: false,
                      child: SearchBarOverlay(
                        onSearch: _search,
                        onClose: _closeSearch,
                        onNext: () => _goToMatch(_match + 1),
                        onPrevious: () => _goToMatch(_match - 1),
                        currentMatch: _matches.isEmpty ? 0 : _match + 1,
                        totalMatches: _matches.length,
                        searching: _searching,
                        message: _searchMessage,
                      ),
                    )
                  else if (_showUI)
                    ViewerToolbar(
                      fileName: p.basename(widget.filePath),
                      onBack: () => Navigator.pop(context),
                      onSearch: _openSearch,
                      onBookmark: _bookmark,
                      onAnnotations: () {
                        if (_ready) {
                          setState(() {
                            _annotating = !_annotating;
                            _showUI = true;
                          });
                        }
                      },
                      onOutline: () => _key.currentState?.openDrawer(),
                      onInfo: () {
                        if (_document != null) {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => DocumentInfoSheet(
                              document: _document!,
                              filePath: widget.filePath,
                              fileSize:
                                  '${(File(widget.filePath).lengthSync() / 1048576).toStringAsFixed(1)} MB',
                            ),
                          );
                        }
                      },
                      onZoomIn: () {
                        if (_ready) _controller.zoomUp();
                      },
                      onZoomOut: () {
                        if (_ready) _controller.zoomDown();
                      },
                      onPrint: () => _output(print: true),
                      onExport: () => _output(print: false),
                      onFullscreen: _fullscreen,
                      onViewMode: _changeMode,
                      onManageAnnotations: _manageAnnotations,
                      onOpen: _openFile,
                    ),
                  if (_annotating)
                    AnnotationToolbar(
                      activeType: _tool,
                      activeColor: _color,
                      onTypeSelected: (t) => setState(() => _tool = t),
                      onColorSelected: (c) => setState(() => _color = c),
                      onClose: () => setState(() => _annotating = false),
                    ),
                  Expanded(
                    key: const ValueKey('document-view'),
                    child: GestureDetector(
                      onTap: () {
                        if (!_annotating) setState(() => _showUI = !_showUI);
                      },
                      child: PdfViewer.file(
                        widget.filePath,
                        controller: _controller,
                        params: PdfViewerParams(
                          backgroundColor: CosmonetColors.bgPrimary,
                          maxScale: 5,
                          onViewerReady: _loaded,
                          onPageChanged: (page) {
                            if (page != null) _saveProgress(page);
                          },
                          layoutPages: (pages, params) =>
                              readerLayout(pages, params, _mode),
                          pagePaintCallbacks: [_paintMatches],
                          pageOverlaysBuilder: (context, rect, page) => [
                            Positioned.fill(
                              child: AnnotationCanvas(
                                annotations: _annotations
                                    .where(
                                      (a) => a.pageNumber == page.pageNumber,
                                    )
                                    .toList(),
                                tool: _annotating ? _tool : null,
                                color: _color,
                                onCreate: (data) =>
                                    _createAnnotation(page.pageNumber, data),
                                onNote: _editNote,
                              ),
                            ),
                          ],
                          errorBannerBuilder: (_, error, stack, ref) => Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Impossibile aprire il documento'),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Torna alla biblioteca'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_showUI && !_annotating)
                    ViewerBottomBar(
                      currentPage: _current,
                      totalPages: _total,
                      onPageChanged: (p) => _controller.goToPage(pageNumber: p),
                      onThumbnails: () => _key.currentState?.openEndDrawer(),
                      onBookmarksList: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => SizedBox(
                          height: MediaQuery.sizeOf(context).height * .65,
                          child: BookmarksPanel(
                            filePath: widget.filePath,
                            currentPage: _current,
                            onPageSelected: (p) {
                              _controller.goToPage(pageNumber: p);
                              Navigator.pop(context);
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (!_showUI)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  right: 8,
                  child: IconButton.filled(
                    tooltip: 'Mostra comandi',
                    onPressed: () => setState(() => _showUI = true),
                    icon: const Icon(Icons.menu),
                  ),
                ),
              if (_busy)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0xAA000000),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _NoteEditor extends StatefulWidget {
  final String initial;
  const _NoteEditor({required this.initial});
  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _input = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nota sul documento'),
    content: TextField(
      controller: _input,
      autofocus: true,
      minLines: 3,
      maxLines: 8,
      maxLength: 1000,
      decoration: const InputDecoration(labelText: 'Testo della nota'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annulla'),
      ),
      FilledButton(
        onPressed: () {
          if (_input.text.trim().isNotEmpty) {
            Navigator.pop(context, _input.text.trim());
          }
        },
        child: const Text('Salva nota'),
      ),
    ],
  );
}
