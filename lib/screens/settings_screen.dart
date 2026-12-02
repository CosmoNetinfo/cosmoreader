import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/recent_files_service.dart';
import '../theme/cosmonet_colors.dart';
import '../theme/text_styles.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loading = true;
  bool _autoResume = true;
  bool _confirmResume = true;
  bool _wakeLock = false;
  String _viewMode = 'continuous';
  double _maxRecent = 30;
  String _version = '—';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _autoResume = prefs.getBool('pref_auto_resume') ?? true;
      _confirmResume = prefs.getBool('pref_show_resume_dialog') ?? true;
      _wakeLock = prefs.getBool('pref_wake_lock') ?? false;
      _viewMode = prefs.getString('pref_view_mode') ?? 'continuous';
      _maxRecent = (prefs.getInt('pref_max_recent') ?? 30)
          .clamp(5, 50)
          .toDouble();
      _version = '${info.version}+${info.buildNumber}';
      _loading = false;
    });
  }

  Future<void> _saveBool(String key, bool value) async =>
      (await SharedPreferences.getInstance()).setBool(key, value);

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Svuotare i recenti?'),
        content: const Text(
          'I documenti rimangono sul dispositivo. Verrà rimossa solo la lista dei file recenti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Svuota recenti'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await RecentFilesService().clearHistory();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lista dei recenti svuotata.')),
      );
    }
  }

  Future<void> _link(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      /* Show an actionable error below. */
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossibile aprire il collegamento.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Impostazioni')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    'La lettura, a modo tuo.',
                    style: CosmonetTextStyles.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Preferenze salvate su questo dispositivo.',
                    style: CosmonetTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  _group('Lettura', [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: DropdownButtonFormField<String>(
                        initialValue: _viewMode,
                        decoration: const InputDecoration(
                          labelText: 'Modalità di lettura predefinita',
                        ),
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(
                            value: 'single',
                            child: Text('Pagina singola · orizzontale'),
                          ),
                          DropdownMenuItem(
                            value: 'continuous',
                            child: Text('Scorrimento continuo'),
                          ),
                          DropdownMenuItem(
                            value: 'double',
                            child: Text('Doppia pagina'),
                          ),
                        ],
                        onChanged: (v) async {
                          if (v == null) return;
                          setState(() => _viewMode = v);
                          await (await SharedPreferences.getInstance())
                              .setString('pref_view_mode', v);
                        },
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Mantieni lo schermo acceso'),
                      subtitle: const Text(
                        'Solo durante la lettura, mentre l’app è in primo piano.',
                      ),
                      value: _wakeLock,
                      onChanged: (v) {
                        setState(() => _wakeLock = v);
                        _saveBool('pref_wake_lock', v);
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Ricorda dove eri rimasto'),
                      subtitle: const Text(
                        'Riprendi dall’ultima pagina quando riapri un PDF.',
                      ),
                      value: _autoResume,
                      onChanged: (value) {
                        setState(() => _autoResume = value);
                        _saveBool('pref_auto_resume', value);
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Chiedi prima di riprendere'),
                      subtitle: const Text(
                        'Scegli se continuare o ricominciare dall’inizio.',
                      ),
                      value: _confirmResume,
                      onChanged: _autoResume
                          ? (value) {
                              setState(() => _confirmResume = value);
                              _saveBool('pref_show_resume_dialog', value);
                            }
                          : null,
                    ),
                  ]),
                  const SizedBox(height: 24),
                  _group('Biblioteca', [
                    ListTile(
                      title: const Text('Documenti nella lista dei recenti'),
                      subtitle: Text(
                        'Fino a ${_maxRecent.round()} PDF. Il limite si applica alla prossima apertura.',
                      ),
                    ),
                    Slider(
                      value: _maxRecent,
                      min: 5,
                      max: 50,
                      divisions: 9,
                      label: '${_maxRecent.round()}',
                      semanticFormatterCallback: (v) =>
                          '${v.round()} documenti',
                      onChanged: (v) => setState(() => _maxRecent = v),
                      onChangeEnd: (v) async =>
                          (await SharedPreferences.getInstance()).setInt(
                            'pref_max_recent',
                            v.round(),
                          ),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.history,
                        color: CosmonetColors.textSecondary,
                      ),
                      title: const Text('Svuota recenti'),
                      subtitle: const Text(
                        'I file originali non vengono eliminati.',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _clearHistory,
                    ),
                  ]),
                  const SizedBox(height: 24),
                  _group('CosmoNet Reader', [
                    ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/icon.png',
                          width: 40,
                          height: 40,
                        ),
                      ),
                      title: const Text('Versione'),
                      subtitle: Text(_version),
                    ),
                    ListTile(
                      leading: const Icon(Icons.language),
                      title: const Text('cosmonet.info'),
                      trailing: const Icon(Icons.open_in_new, size: 18),
                      onTap: () => _link('https://www.cosmonet.info'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.code),
                      title: const Text('Progetto su GitHub'),
                      trailing: const Icon(Icons.open_in_new, size: 18),
                      onTap: () =>
                          _link('https://github.com/CosmoNetinfo/cosmoreader'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.article_outlined),
                      title: const Text('Licenze delle dipendenze'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'CosmoNet Reader',
                        applicationVersion: _version,
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
  );

  Widget _group(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: CosmonetTextStyles.titleMedium),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          color: CosmonetColors.bgSecondary,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: CosmonetColors.divider),
        ),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 16, endIndent: 16),
              children[i],
            ],
          ],
        ),
      ),
    ],
  );
}
