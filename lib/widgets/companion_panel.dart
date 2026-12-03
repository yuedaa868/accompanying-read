import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';

/// 伴读主面板：回顾 / 人物 / 目录 三个标签。
/// 全部数据按「当前阅读进度」裁剪，保证不剧透。
class CompanionPanel extends StatefulWidget {
  final AppState app;
  final int initialTab;
  final VoidCallback onImport;

  const CompanionPanel({
    super.key,
    required this.app,
    this.initialTab = 0,
    required this.onImport,
  });

  @override
  State<CompanionPanel> createState() => _CompanionPanelState();
}

class _CompanionPanelState extends State<CompanionPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tab =
      TabController(length: 3, vsync: this, initialIndex: widget.initialTab);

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
                  icon: const Icon(Icons.file_open_outlined),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tab,
            tabs: [
              Tab(text: I18n.of(context, 'tab.recap')),
              Tab(text: I18n.of(context, 'tab.people')),
              Tab(text: I18n.of(context, 'tab.toc')),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _RecapTab(app: app),
                _PeopleTab(app: app),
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
            subtitle: Text('${app.overallPercent}%'),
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
            // 「继续阅读」= 回到当前章，不能 step(+1) 白跳一章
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
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          I18n.of(context, 'people.first', {'n': '${c.chapter + 1}'}),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        IconButton(
                          tooltip: I18n.of(context, 'people.note'),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _editNote(context, c.name, c.note),
                        ),
                      ],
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

  /// 备注对话框：给人物一句话身份，如「女主」「A 的哥哥」
  Future<void> _editNote(BuildContext context, String name, String note) async {
    final controller = TextEditingController(text: note);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(I18n.of(ctx, 'people.noteTitle')),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: I18n.of(ctx, 'people.note'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(I18n.of(ctx, 'import.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(I18n.of(ctx, 'people.noteSave')),
          ),
        ],
      ),
    );
    if (result != null) {
      await app.updateCastNote(name, result);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(result.isEmpty
                ? I18n.of(context, 'people.auto')
                : '$name · $result'),
          ));
      }
    }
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
        Text(I18n.of(context, 'toc.progress', {'p': '${app.overallPercent}'}),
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
