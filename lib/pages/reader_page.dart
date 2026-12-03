import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../services/idioms.dart';
import '../widgets/companion_panel.dart';
import '../widgets/pinyin_sheet.dart';
import 'import_page.dart';
import 'settings_page.dart';

/// 独立阅读器：自带正文排版 + 右下角「伴读」浮窗气泡。
/// 双击任意字/成语 → 读音卡；单击人名 → 轻提示。
class ReaderPage extends StatefulWidget {
  final AppState app;
  const ReaderPage({super.key, required this.app});

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  final _scroll = ScrollController();
  Timer? _tipTimer;
  String? _tipName;
  String? _tipRole;
  bool _recapDismissed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  AppState get app => widget.app;

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final f = max <= 0 ? 1.0 : (_scroll.position.pixels / max);
    app.updateFraction(f);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final chapter = app.chapter;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Text(
          app.book?.title ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          IconButton(
            tooltip: I18n.of(context, 'reader.settings'),
            onPressed: _openReaderSettings,
            icon: const Icon(Icons.text_fields, size: 20),
          ),
          IconButton(
            tooltip: I18n.of(context, 'import.title'),
            onPressed: _openImport,
            icon: const Icon(Icons.file_open_outlined, size: 20),
          ),
          IconButton(
            tooltip: I18n.of(context, 'settings.title'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SettingsPage(app: app)),
            ),
            icon: const Icon(Icons.settings_outlined, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            chapter == null
                ? _emptyState(context)
                : ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 120),
                    children: [
                      if (app.needsRecap && !_recapDismissed)
                        _recapBanner(context),
                      Text(
                        chapter.title,
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.4,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._paragraphs(context, chapter.text),
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          '— ${I18n.of(context, 'toc.chapters', {'n': '${app.book!.chapters.length}'})} —',
                          style: TextStyle(fontSize: 11, color: cs.outline),
                        ),
                      ),
                    ],
                  ),
            if (_tipName != null) _tipCard(context),
            Positioned(right: 16, bottom: 24, child: _bubble(context)),
          ],
        ),
      ),
      bottomNavigationBar: _bottomBar(context),
    );
  }

  Widget _emptyState(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 44, color: cs.outline),
            const SizedBox(height: 12),
            Text(I18n.of(context, 'recap.none'),
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openImport,
              icon: const Icon(Icons.file_open_outlined),
              label: Text(I18n.of(context, 'import.title')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recapBanner(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            I18n.of(context, 'recap.openTip'),
            style: TextStyle(fontSize: 13, color: cs.onTertiaryContainer),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              TextButton(
                onPressed: () => _openPanel(0),
                child: Text(I18n.of(context, 'recap.show')),
              ),
              TextButton(
                onPressed: () => setState(() => _recapDismissed = true),
                child: Text(I18n.of(context, 'recap.skip')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 正文逐段渲染；每段用 GestureDetector + TextPainter 做字符级命中。
  List<Widget> _paragraphs(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: 17 * app.prefs.fontScale,
      height: 1.85,
      color: cs.onSurface,
    );
    final paras = text.split('\n').where((s) => s.trim().isNotEmpty).toList();
    return [
      for (final p in paras)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _TapText(
            text: p,
            style: style,
            onDoubleTapChar: (index) => _onDoubleTap(p, index),
            onTapChar: (index) => _onTap(p, index),
          ),
        ),
    ];
  }

  /// 双击：只交给读音卡（由它按需朗读），避免这里和卡片各读一次。
  Future<void> _onDoubleTap(String para, int index) async {
    if (index < 0 || index >= para.length) return;
    final idiom = Idioms.at(para, index);
    final word = idiom ?? para[index];
    await showPinyinSheet(context, app, word);
  }

  void _onTap(String para, int index) {
    if (!app.prefs.autoTip) return;
    final name = _castNameAt(para, index);
    if (name == null) return;
    final member = app.cast.firstWhere((c) => c.name == name);
    setState(() {
      _tipName = name;
      _tipRole = member.note.isNotEmpty ? member.note : I18n.of(context, 'people.auto');
    });
    app.markSeen(name);
    _tipTimer?.cancel();
    _tipTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _tipName = null);
    });
  }

  String? _castNameAt(String para, int index) {
    for (final c in app.cast) {
      final start = index - c.name.length + 1;
      for (var s = start < 0 ? 0 : start; s <= index; s++) {
        if (s + c.name.length > para.length) continue;
        if (para.substring(s, s + c.name.length) == c.name) return c.name;
      }
    }
    return null;
  }

  Widget _tipCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Positioned(
      left: 16,
      right: 16,
      bottom: 92,
      child: Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(16),
        color: cs.surfaceContainerHigh,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(I18n.of(context, 'tip.ai'),
                        style: TextStyle(
                            fontSize: 10, color: cs.onSecondaryContainer)),
                  ),
                  const SizedBox(width: 6),
                  Text(_tipName ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                ],
              ),
              const SizedBox(height: 3),
              Text(_tipRole ?? '',
                  style: TextStyle(
                      fontSize: 12, color: cs.onSurfaceVariant, height: 1.4)),
              const SizedBox(height: 5),
              GestureDetector(
                onTap: () {
                  setState(() => _tipName = null);
                  _openPanel(1);
                },
                child: Text(I18n.of(context, 'tip.more'),
                    style: TextStyle(fontSize: 11, color: cs.primary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final unseen = app.cast.where((c) => !app.isSeen(c.name)).length;
    return FloatingActionButton(
      heroTag: 'companion',
      backgroundColor: cs.primaryContainer,
      foregroundColor: cs.onPrimaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onPressed: () => _openPanel(0),
      child: Badge(
        isLabelVisible: unseen > 0,
        label: Text('$unseen'),
        child: Text(
          I18n.of(context, 'bubble'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  void _openPanel(int index) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => CompanionPanel(app: app, initialTab: index, onImport: () {
        Navigator.of(context).pop();
        _openImport();
      }),
    );
  }

  void _openReaderSettings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _ReaderSettingsSheet(app: app),
    );
  }

  void _openImport() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ImportPage(app: app)),
    );
  }

  Widget _bottomBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final i = app.chapterIndex;
    final total = app.book?.chapters.length ?? 1;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        border: Border(top: BorderSide(color: cs.outlineVariant, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              TextButton(
                onPressed: i > 0 ? () => app.step(-1) : null,
                child: Text(I18n.of(context, 'nav.prev')),
              ),
              Expanded(
                child: Text(
                  '${app.overallPercent}%  ·  ${i + 1}/$total',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
              ),
              TextButton(
                onPressed: i < total - 1 ? () => app.step(1) : null,
                child: Text(I18n.of(context, 'nav.next')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 阅读设置：字号 + 主题，直接作用于当前页。
class _ReaderSettingsSheet extends StatelessWidget {
  final AppState app;
  const _ReaderSettingsSheet({required this.app});

  @override
  Widget build(BuildContext context) {
    const scales = [0.85, 1.0, 1.15, 1.3];
    const labels = ['reader.small', 'reader.standard', 'reader.large', 'reader.xlarge'];
    final idx = scales.indexOf(app.prefs.fontScale);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(I18n.of(context, 'reader.settings'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          Text(I18n.of(context, 'reader.font'),
              style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<double>(
            segments: [
              for (var k = 0; k < scales.length; k++)
                ButtonSegment(value: scales[k], label: Text(I18n.of(context, labels[k]))),
            ],
            selected: {scales[idx < 0 ? 1 : idx]},
            onSelectionChanged: (s) => app.setFontScale(s.first),
          ),
          const SizedBox(height: 20),
          Text(I18n.of(context, 'reader.theme'),
              style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'system', label: Text(I18n.of(context, 'reader.system'))),
              ButtonSegment(value: 'light', label: Text(I18n.of(context, 'reader.light'))),
              ButtonSegment(value: 'dark', label: Text(I18n.of(context, 'reader.dark'))),
            ],
            selected: {app.prefs.themeMode},
            onSelectionChanged: (s) => app.setThemeMode(s.first),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(I18n.of(context, 'settings.autoTip')),
            value: app.prefs.autoTip,
            onChanged: (_) => app.toggleAutoTip(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(I18n.of(context, 'settings.speak')),
            value: app.prefs.speak,
            onChanged: (_) => app.toggleSpeak(),
          ),
        ],
      ),
    );
  }
}

/// 段落控件：用 TextPainter 把点击坐标换算成字符下标，
/// 避免为每个字建 GestureRecognizer 带来的内存与性能问题。
class _TapText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final ValueChanged<int> onDoubleTapChar;
  final ValueChanged<int> onTapChar;

  const _TapText({
    required this.text,
    required this.style,
    required this.onDoubleTapChar,
    required this.onTapChar,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int indexAt(Offset local) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: TextDirection.ltr,
            maxLines: null,
          )..layout(maxWidth: constraints.maxWidth);
          final pos = painter.getPositionForOffset(local);
          painter.dispose();
          return pos.offset.clamp(0, text.length - 1);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => onTapChar(indexAt(d.localPosition)),
          onDoubleTapDown: (d) => onDoubleTapChar(indexAt(d.localPosition)),
          child: Text.rich(TextSpan(text: text, style: style)),
        );
      },
    );
  }
}
