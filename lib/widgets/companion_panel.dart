import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';

/// 浮窗主面板：回顾 / 人物 / 讨论 / 目录 四个标签。
/// 全部数据都按「当前阅读进度」裁剪，保证不剧透。
class CompanionPanel extends StatefulWidget {
  final AppState app;
  final VoidCallback onImport;

  const CompanionPanel({super.key, required this.app, required this.onImport});

  @override
  State<CompanionPanel> createState() => _CompanionPanelState();
}

class _CompanionPanelState extends State<CompanionPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 4, vsync: this);
  bool locked = false;

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final cs = Theme.of(context).colorScheme;

    return FractionallySizedBox(
      heightFactor: 0.72,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: cs.primaryContainer,
                  child: Text(
                    I18n.of(context, 'bubble'),
                    style: TextStyle(fontSize: 12, color: cs.onPrimaryContainer),
                  ),
                ),
                const SizedBox(width: 10),
                Text(I18n.of(context, 'app'),
                    style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                IconButton(
                  tooltip: I18n.of(context, 'import.title'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onImport();
                  },
                  icon: const Icon(Icons.file_upload_outlined),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tab,
            tabs: [
              Tab(text: I18n.of(context, 'tab.recap')),
              Tab(text: I18n.of(context, 'tab.people')),
              Tab(text: I18n.of(context, 'tab.chat')),
              Tab(text: I18n.of(context, 'tab.toc')),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _RecapTab(app: app),
                _PeopleTab(app: app),
                _ChatTab(app: app, locked: locked, onLockChanged: (v) {
                  setState(() => locked = v);
                }),
                _TocTab(app: app, onImport: widget.onImport),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ---------------- 回顾 ---------------- */

class _RecapTab extends StatelessWidget {
  final AppState app;
  const _RecapTab({required this.app});

  @override
  Widget build(BuildContext context) {
    final chapter = app.chapter;
    final prev = app.chapterIndex > 0
        ? app.book!.chapters[app.chapterIndex - 1]
        : null;
    final cs = Theme.of(context).colorScheme;

    if (chapter == null || prev == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(I18n.of(context, 'recap.none')),
      );
    }

    final paras = prev.text.split('\n').where((s) => s.trim().isNotEmpty).toList();
    final last = paras.isEmpty ? '' : paras.last;
    final second = paras.length > 1 ? paras[paras.length - 2] : last;
    final cast = app.cast.where((c) => c.chapter <= app.chapterIndex).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (app.daysSinceRead >= 3)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.tertiaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              I18n.of(context, 'recap.days', {'n': '${app.daysSinceRead}'}),
              style: TextStyle(color: cs.onTertiaryContainer, fontSize: 12, height: 1.5),
            ),
          ),
        Text(I18n.of(context, 'recap.last'),
            style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(prev.title),
            subtitle: Text('${app.progress.percent}%'),
          ),
        ),
        const SizedBox(height: 16),
        Text(I18n.of(context, 'recap.points'),
            style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        _point(context, 1, second),
        _point(context, 2, last),
        _point(
          context,
          3,
          cast.isEmpty ? '—' : cast.map((c) => c.name).join('、'),
        ),
        const SizedBox(height: 8),
        Text(I18n.of(context, 'recap.noSpoiler'),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () {
            app.step(1);
            Navigator.of(context).pop();
          },
          child: Text(I18n.of(context, 'recap.continue')),
        ),
      ],
    );
  }

  Widget _point(BuildContext context, int n, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 9,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text('$n',
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                )),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(height: 1.6))),
        ],
      ),
    );
  }
}

/* ---------------- 人物 ---------------- */

class _PeopleTab extends StatelessWidget {
  final AppState app;
  const _PeopleTab({required this.app});

  @override
  Widget build(BuildContext context) {
    final i = app.chapterIndex;
    final shown = app.cast.where((c) => c.chapter <= i).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(I18n.of(context, 'people.title'),
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(I18n.of(context, 'people.sub'),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          Text(I18n.of(context, 'people.empty'))
        else
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final c in shown)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.person_outline,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Row(
                      children: [
                        Text(c.name),
                        const SizedBox(width: 6),
                        if (c.chapter == i)
                          _chip(context, I18n.of(context, 'people.new')),
                      ],
                    ),
                    subtitle: Text(
                      c.note.isNotEmpty
                          ? c.note
                          : (c.auto
                              ? I18n.of(context, 'people.auto')
                              : I18n.of(context, 'people.first', {'n': '${c.chapter + 1}'})),
                    ),
                    trailing: Text(
                      I18n.of(context, 'people.first', {'n': '${c.chapter + 1}'}),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _chip(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 10, color: cs.onTertiaryContainer)),
    );
  }
}

/* ---------------- 讨论 ---------------- */

class _ChatTab extends StatefulWidget {
  final AppState app;
  final bool locked;
  final ValueChanged<bool> onLockChanged;

  const _ChatTab({
    required this.app,
    required this.locked,
    required this.onLockChanged,
  });

  @override
  State<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<_ChatTab> {
  final _controller = TextEditingController();
  final List<String> _mine = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.app.chapterIndex;
    final chapter = widget.app.chapter;

    if (widget.locked) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 32),
              const SizedBox(height: 10),
              Text(I18n.of(context, 'chat.lockTitle', {'n': '${i + 5}'}),
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(I18n.of(context, 'chat.lockDesc', {'n': '${i + 5}'}),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => widget.onLockChanged(false),
                child: Text(I18n.of(context, 'chat.back')),
              ),
            ],
          ),
        ),
      );
    }

    final quote = (chapter?.text ?? '').split('\n').first;
    final snippet = quote.length > 26 ? '${quote.substring(0, 26)}…' : quote;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${I18n.of(context, 'chat.sub', {'n': '${i + 1}'})} · '
                  '${I18n.of(context, 'chat.range', {'n': '${i + 1}'})}',
                  style: const TextStyle(fontSize: 12, height: 1.6),
                ),
              ),
              const SizedBox(height: 8),
              Text(I18n.of(context, 'chat.notice'),
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              _post(context, '林间有声', '「$snippet」这句你怎么理解？'),
              _post(context, '青苔', '这个人物在这里的反应有点反常，比起生气更像心虚。'),
              for (final m in _mine) _post(context, '我', m),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => widget.onLockChanged(true),
                child: Text(I18n.of(context, 'chat.lock')),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: I18n.of(context, 'chat.hint'),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _send,
                  icon: const Icon(Icons.send),
                  tooltip: I18n.of(context, 'chat.post'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(I18n.of(context, 'chat.empty'))));
      return;
    }
    setState(() {
      _mine.add(text);
      _controller.clear();
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(I18n.of(context, 'chat.posted'))));
  }

  Widget _post(BuildContext context, String name, String text) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                  child: Text(name.substring(0, 1),
                      style: const TextStyle(fontSize: 11)),
                ),
                const SizedBox(width: 8),
                Text(name, style: Theme.of(context).textTheme.labelLarge),
              ],
            ),
            const SizedBox(height: 6),
            Text(text, style: const TextStyle(fontSize: 13, height: 1.5)),
          ],
        ),
      ),
    );
  }
}

/* ---------------- 目录 ---------------- */

class _TocTab extends StatelessWidget {
  final AppState app;
  final VoidCallback onImport;

  const _TocTab({required this.app, required this.onImport});

  @override
  Widget build(BuildContext context) {
    final book = app.book!;
    final i = app.chapterIndex;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(book.title,
                  style: Theme.of(context).textTheme.titleSmall),
            ),
            Text(I18n.of(context, 'toc.chapters', {'n': '${book.chapters.length}'}),
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 4),
        Text(I18n.of(context, 'toc.progress', {'p': '${app.progress.percent}'}),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 10),
        for (var k = 0; k < book.chapters.length; k++)
          Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              dense: true,
              title: Text(
                book.chapters[k].title,
                style: TextStyle(
                    fontWeight: k == i ? FontWeight.w500 : FontWeight.w400),
              ),
              trailing: Text(
                k < i
                    ? I18n.of(context, 'toc.read')
                    : k == i
                        ? I18n.of(context, 'toc.now')
                        : I18n.of(context, 'toc.unread'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              onTap: () {
                app.goChapter(k);
                Navigator.of(context).pop();
              },
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () {
            Navigator.of(context).pop();
            onImport();
          },
          child: Text(I18n.of(context, 'toc.import')),
        ),
      ],
    );
  }
}
