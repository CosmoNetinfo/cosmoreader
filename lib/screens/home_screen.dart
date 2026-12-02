import 'dart:io';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import '../models/recent_file.dart';
import '../services/recent_files_service.dart';
import '../theme/cosmonet_colors.dart';
import '../theme/text_styles.dart';
import '../widgets/recent_file_card.dart';
import 'pdf_viewer_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = RecentFilesService();
  final _searchController = TextEditingController();
  List<RecentFile> _files = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final files = await _service.getRecentFiles();
      if (!mounted) return;
      setState(() {
        _files = files;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Impossibile caricare i documenti recenti.';
        });
      }
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (!mounted) return;
      final path = result?.files.single.path;
      if (path != null) await _openFile(path);
    } catch (_) {
      if (mounted) {
        _message('Impossibile aprire il selettore dei file. Riprova.');
      }
    }
  }

  void _message(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _openFile(String path) async {
    if (!await File(path).exists()) {
      if (mounted) {
        _message(
          'File non disponibile. Potrebbe essere stato spostato o eliminato.',
        );
      }
      return;
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PdfViewerScreen(filePath: path)),
    );
    if (mounted) await _load();
  }

  Future<void> _settings() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.keyO, control: true): _pickFile,
    },
    child: Focus(
      autofocus: true,
      child: Scaffold(
        body: DropTarget(
          onDragEntered: (_) => setState(() => _dragging = true),
          onDragExited: (_) => setState(() => _dragging = false),
          onDragDone: (details) {
            setState(() => _dragging = false);
            final files = details.files.where(
              (f) => f.path.toLowerCase().endsWith('.pdf'),
            );
            if (files.isEmpty) {
              _message('Trascina un file PDF.');
              return;
            }
            _openFile(files.first.path);
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: _dragging
                  ? Border.all(color: CosmonetColors.accentCyan, width: 3)
                  : null,
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 1000;
                  return Row(
                    children: [
                      if (wide) _sidebar(),
                      Expanded(
                        child: Column(
                          children: [
                            _header(wide),
                            Expanded(
                              child: _library(
                                constraints.maxWidth - (wide ? 232 : 0),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _brand() => Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.asset('assets/icon.png', width: 36, height: 36),
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: Text(
          'CosmoNet Reader',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );

  Widget _sidebar() => Container(
    width: 232,
    decoration: const BoxDecoration(
      color: CosmonetColors.bgSecondary,
      border: Border(right: BorderSide(color: CosmonetColors.divider)),
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _brand(),
        const SizedBox(height: 40),
        FilledButton.icon(
          onPressed: _pickFile,
          icon: const Icon(Icons.add, size: 20),
          label: const Text('Apri un PDF'),
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: CosmonetColors.accentBlue.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.library_books_outlined,
                color: CosmonetColors.accentCyan,
                size: 20,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'La tua biblioteca',
                  style: TextStyle(color: CosmonetColors.accentCyan),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.settings_outlined),
          title: const Text('Impostazioni'),
          onTap: _settings,
        ),
        const Divider(),
        const SizedBox(height: 20),
        const Row(
          children: [
            Icon(
              Icons.lock_outline,
              size: 16,
              color: CosmonetColors.textSecondary,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'I tuoi file, sul tuo dispositivo',
                style: TextStyle(
                  fontSize: 11,
                  color: CosmonetColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    ),
  );

  Widget _header(bool wide) => Container(
    padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 20, vertical: 14),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: CosmonetColors.divider)),
    ),
    child: Row(
      children: [
        Expanded(
          child: wide
              ? const Text(
                  'Biblioteca',
                  style: TextStyle(fontWeight: FontWeight.w600),
                )
              : _brand(),
        ),
        if (wide)
          const Text(
            'PDF · Senza pubblicità',
            style: TextStyle(color: CosmonetColors.textSecondary, fontSize: 12),
          ),
        if (!wide)
          IconButton(
            onPressed: _settings,
            tooltip: 'Impostazioni',
            icon: const Icon(Icons.settings_outlined),
          ),
      ],
    ),
  );

  Widget _library(double width) {
    final compact = width < 600;
    final visible = _files
        .where((f) => f.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            compact ? 20 : 40,
            compact ? 28 : 40,
            compact ? 20 : 40,
            24,
          ),
          sliver: SliverList.list(
            children: [
              Text(
                'Il piacere di leggere.',
                style: CosmonetTextStyles.titleLarge.copyWith(
                  fontSize: compact ? 30 : 38,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Apri un PDF o riprendi da dove eri rimasto.',
                style: CosmonetTextStyles.bodyLarge.copyWith(
                  color: CosmonetColors.textSecondary,
                ),
              ),
              const SizedBox(height: 28),
              _openPanel(compact),
              const SizedBox(height: 32),
              Row(
                children: [
                  Text(
                    'Documenti recenti',
                    style: CosmonetTextStyles.titleMedium,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_files.length}',
                    style: CosmonetTextStyles.labelSmall,
                  ),
                ],
              ),
              if (_files.isNotEmpty) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Filtra per nome del documento',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Cancella filtro',
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_loading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (_error != null)
          SliverToBoxAdapter(
            child: _notice(
              Icons.error_outline,
              _error!,
              'Ricarica la biblioteca per riprovare.',
              retry: true,
            ),
          )
        else if (_files.isEmpty)
          SliverToBoxAdapter(
            child: _notice(
              Icons.auto_stories_outlined,
              'La tua prossima lettura parte da qui.',
              'I PDF che apri compariranno in questa biblioteca.',
            ),
          )
        else if (visible.isEmpty)
          SliverToBoxAdapter(
            child: _notice(
              Icons.search_off,
              'Nessun documento trovato',
              'Prova con un altro nome o cancella il filtro.',
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              compact ? 20 : 40,
              0,
              compact ? 20 : 40,
              32,
            ),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final columns = (constraints.crossAxisExtent / 340)
                    .floor()
                    .clamp(1, 4);
                // Rows size themselves to their text, including accessibility scaling.
                return SliverList.builder(
                  itemCount: (visible.length / columns).ceil(),
                  itemBuilder: (context, row) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: List.generate(columns, (column) {
                        final index = row * columns + column;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: column < columns - 1 ? 14 : 0,
                            ),
                            child: index >= visible.length
                                ? const SizedBox.shrink()
                                : RecentFileCard(
                                    file: visible[index],
                                    onTap: () => _openFile(visible[index].path),
                                    onDelete: () async {
                                      await _service.removeFile(
                                        visible[index].path,
                                      );
                                      await _load();
                                    },
                                  ),
                          ),
                        );
                      }),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _openPanel(bool compact) => Container(
    padding: EdgeInsets.all(compact ? 20 : 28),
    decoration: BoxDecoration(
      color: CosmonetColors.bgSecondary,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: CosmonetColors.divider),
    ),
    child: compact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _openCopy(),
              const SizedBox(height: 20),
              SizedBox(width: double.infinity, child: _openButton()),
            ],
          )
        : Row(
            children: [
              Expanded(child: _openCopy()),
              const SizedBox(width: 24),
              _openButton(),
            ],
          ),
  );

  Widget _openCopy() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(
        Icons.folder_open_outlined,
        size: 28,
        color: CosmonetColors.accentCyan,
      ),
      const SizedBox(height: 16),
      Text(
        'Un documento, tutto lo spazio.',
        style: CosmonetTextStyles.titleMedium,
      ),
      const SizedBox(height: 6),
      Text(
        'Scegli un PDF dal tuo dispositivo e inizia a leggere.',
        style: CosmonetTextStyles.bodyMedium,
      ),
    ],
  );

  Widget _openButton() => FilledButton.icon(
    onPressed: _pickFile,
    icon: const Icon(Icons.add, size: 20),
    label: const Text('Apri un PDF'),
  );

  Widget _notice(
    IconData icon,
    String title,
    String subtitle, {
    bool retry = false,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
    child: Column(
      children: [
        Icon(icon, size: 36, color: CosmonetColors.textDisabled),
        const SizedBox(height: 16),
        Text(
          title,
          style: CosmonetTextStyles.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: CosmonetTextStyles.bodyMedium,
          textAlign: TextAlign.center,
        ),
        if (retry) TextButton(onPressed: _load, child: const Text('Riprova')),
      ],
    ),
  );
}
