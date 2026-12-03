import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../models/models.dart';
import '../services/book_fetcher.dart';

/// 导入页：本地文件 / 粘贴文本。
/// 不做网址抓取——版权与审核风险不可控，且上架后容易被 5.2 拒。
class ImportPage extends StatefulWidget {
  final AppState app;
  const ImportPage({super.key, required this.app});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final _title = TextEditingController();
  final _text = TextEditingController();

  bool _busy = false;
  String? _error;
  String? _fileName;
  Book? _preview;

  @override
  void dispose() {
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
              Tab(text: I18n.of(context, 'import.file')),
              Tab(text: I18n.of(context, 'import.paste')),
            ],
          ),
        ),
        body: _preview == null
            ? TabBarView(children: [_fileTab(), _pasteTab()])
            : _previewView(),
      ),
    );
  }

  Widget _fileTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(I18n.of(context, 'import.sub'),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(Icons.description_outlined,
                    size: 44, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 12),
                Text(I18n.of(context, 'import.fileHint'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _pickFile,
                    icon: const Icon(Icons.folder_open_outlined),
                    label: Text(I18n.of(context, 'import.pick')),
                  ),
                ),
                if (_fileName != null) ...[
                  const SizedBox(height: 12),
                  Text(_fileName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(_error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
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
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: I18n.of(context, 'import.bookName'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          maxLines: 10,
          minLines: 6,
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
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ],
    );
  }

  Widget _previewView() {
    final b = _preview!;
    final chars = b.chapters.fold<int>(0, (s, c) => s + c.text.length);
    final first = b.chapters.isEmpty ? '' : b.chapters.first.text;
    final snippet = first.length > 80 ? '${first.substring(0, 80)}…' : first;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(b.title),
            subtitle: Text(
              '${I18n.of(context, 'import.preview', {'n': '${b.chapters.length}'})} · '
              '${I18n.of(context, 'import.size', {'n': '$chars'})}',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(snippet, style: Theme.of(context).textTheme.bodySmall),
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

  Future<void> _pickFile() async {
    setState(() => _error = null);
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['txt'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final f = res.files.single;

      setState(() => _busy = true);
      final bytes = f.bytes ?? await File(f.path!).readAsBytes();
      final text = BookFetcher.decodeBytes(bytes);
      if (text.trim().isEmpty) {
        setState(() {
          _busy = false;
          _error = I18n.of(context, 'import.emptyFile');
        });
        return;
      }
      final title = f.name.replaceAll(RegExp(r'\.txt$', caseSensitive: false), '');
      setState(() {
        _busy = false;
        _fileName = f.name;
        _preview = BookFetcher.fromText(title, text);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = I18n.of(context, 'import.fail', {'e': '$e'});
      });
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

    // 覆盖式导入会丢当前书的进度，先确认（示例书不拦）
    if (widget.app.book != null && widget.app.book!.id != 'demo') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(I18n.of(ctx, 'import.replaceTitle')),
          content: Text(I18n.of(ctx, 'import.replaceBody')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(I18n.of(ctx, 'import.cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(I18n.of(ctx, 'import.replace')),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busy = true);
    await widget.app.importBook(b);
    if (!mounted) return;
    final msg = I18n.of(context, 'import.done', {
      't': b.title,
      'n': '${b.chapters.length}',
    });
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }
}
