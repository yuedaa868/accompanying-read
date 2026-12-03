import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/storage.dart';
import '../i18n.dart';
import '../models/models.dart';

class SettingsPage extends StatefulWidget {
  final AppState app;
  const SettingsPage({super.key, required this.app});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final _base = TextEditingController(text: widget.app.config.baseUrl);
  late final _key = TextEditingController(text: widget.app.config.apiKey);
  late final _model = TextEditingController(text: widget.app.config.modelId);
  String? _status;

  @override
  void dispose() {
    _base.dispose();
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final prefs = app.prefs;

    return Scaffold(
      appBar: AppBar(title: Text(I18n.of(context, 'settings.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(I18n.of(context, 'settings.lang'),
              style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'zh', label: Text('中文')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {prefs.lang},
            onSelectionChanged: (s) => app.setLang(s.first),
          ),
          const SizedBox(height: 4),
          Text(I18n.of(context, 'settings.langHint'),
              style: Theme.of(context).textTheme.bodySmall),
          const Divider(height: 28),
          Text(I18n.of(context, 'settings.reading'),
              style: Theme.of(context).textTheme.labelLarge),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(I18n.of(context, 'settings.autoTip')),
            value: prefs.autoTip,
            onChanged: (_) => app.toggleAutoTip(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(I18n.of(context, 'settings.speak')),
            value: prefs.speak,
            onChanged: (_) => app.toggleSpeak(),
          ),
          const Divider(height: 28),
          Text(I18n.of(context, 'settings.model'),
              style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          TextField(
            controller: _base,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: I18n.of(context, 'settings.baseUrl'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _key,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: I18n.of(context, 'settings.apiKey'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _model,
            decoration: InputDecoration(
              labelText: I18n.of(context, 'settings.modelId'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 6),
          Text(I18n.of(context, 'settings.helper'),
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  child: Text(I18n.of(context, 'settings.save')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    final ok = _base.text.trim().startsWith('http') &&
                        _key.text.trim().isNotEmpty &&
                        _model.text.trim().isNotEmpty;
                    setState(() => _status =
                        ok ? '${I18n.of(context, 'settings.saved')} · OK' : '请填写完整的三项配置');
                  },
                  child: Text(I18n.of(context, 'settings.check')),
                ),
              ),
            ],
          ),
          if (_status != null) ...[
            const SizedBox(height: 8),
            Text(_status!, style: Theme.of(context).textTheme.bodySmall),
          ],
          const Divider(height: 28),
          Text(I18n.of(context, 'settings.storage'),
              style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  dense: true,
                  title: const Text('margin.prefs'),
                  trailing: Text('${Storage.prefsBytes()} B',
                      style: Theme.of(context).textTheme.bodySmall),
                ),
                ListTile(
                  dense: true,
                  title: Text(app.book?.title ?? ''),
                  subtitle: Text(I18n.of(context, 'settings.storage')),
                  trailing: Text(
                    I18n.of(context, 'toc.chapters',
                        {'n': '${app.book?.chapters.length ?? 0}'}),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () async {
              await app.clearAll();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                    content: Text(I18n.of(context, 'settings.cleared'))));
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(I18n.of(context, 'settings.clear')),
          ),
          const SizedBox(height: 20),
          Text(
            '${I18n.of(context, 'settings.version')} 1.0.0 (1)',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    await widget.app.saveConfig(ModelConfig(
      baseUrl: _base.text.trim(),
      apiKey: _key.text.trim(),
      modelId: _model.text.trim(),
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(I18n.of(context, 'settings.saved'))));
  }
}
