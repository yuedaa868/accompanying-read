import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../models/models.dart';
import '../services/book_fetcher.dart';

/// 导入页：网址 / 粘贴 两种来源（文件导入需再引 file_picker 包，课程版先不做）。
class ImportPage extends StatefulWidget {
  final AppState app;
  const ImportPage({super.key, required this.app});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _url = TextEditingController();
  final _title = TextEditingController();
  final _text = TextEditingController();

  bool _busy = false;
  String? _error;
  Book? _preview;

  @override
  void dispose() {
    _url.dispose();
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(I18n.of(context, 'import.title')),
          bottom: TabBar(
            tabs: [
              Tab(text: I18n.of(context, 'import.url')),
              Tab(text: I18n.of(context, 'import.paste')),
            ],
          ),
        ),
        body: _preview == null
            ? TabBarView(children: [_urlTab(), _pasteTab()])
            : _previewView(),
      ),
    );
  }

  Widget _urlTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(I18n.of(context, 'import.sub'),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: I18n.of(context, 'import.url'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _fetch,
          child: Text(_busy ? '…' : I18n.of(context, 'import.fetch')),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ],
    );
  }

  Widget _pasteTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(I18n.of(context, 'import.hint'),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        TextField(
          controller: _title,
          decoration: InputDecoration(
            labelText: I18n.of(context, 'import.bookName'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          maxLines: 10,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _parsePaste,
          child: Text(I18n.of(context, 'import.parse')),
        ),
      ],
    );
  }

  Widget _previewView() {
    final b = _preview!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: ListTile(
            title: Text(b.title),
            subtitle: Text(I18n.of(context, 'import.preview', {'n': '${b.chapters.length}'})),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          b.chapters.isEmpty
              ? ''
              : '${b.chapters.first.title} · ${b.chapters.first.text.substring(0, b.chapters.first.text.length.clamp(0, 60))}…',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _busy ? null : _confirm,
          child: Text(I18n.of(context, 'import.confirm')),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => setState(() {
            _preview = null;
            _error = null;
          }),
          child: Text(I18n.of(context, 'import.cancel')),
        ),
      ],
    );
  }

  Future<void> _fetch() async {
    final url = _url.text.trim();
    if (url.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final book = await BookFetcher.fetchUrl(url);
      if (!mounted) return;
      setState(() => _preview = book);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = I18n.of(context, 'import.fail', {'e': '$e'}));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _parsePaste() {
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _error = I18n.of(context, 'import.empty'));
      return;
    }
    setState(() {
      _error = null;
      _preview = BookFetcher.fromPastedText(_title.text, text);
    });
  }

  Future<void> _confirm() async {
    final b = _preview;
    if (b == null) return;
    setState(() => _busy = true);
    await widget.app.importBook(b);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(I18n.of(context, 'import.done',
            {'t': b.title, 'n': '${b.chapters.length}'})),
      ));
  }
}
