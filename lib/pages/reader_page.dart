import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../services/idioms.dart';
import '../services/pronunciation_service.dart';
import '../widgets/companion_panel.dart';
import '../widgets/pinyin_sheet.dart';
import 'import_page.dart';
import 'settings_page.dart';

/// 阅读页：宿主正文 + 右下角浮窗气泡。
/// 双击任意字/词 → 读音卡；单击人名 → 轻提示。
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

  @override
  void dispose() {
    _tipTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  AppState get app => widget.app;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final chapter = app.chapter;

    return Scaffold(
      backgroundColor: const Color(0xFFF3EDE1), // 宿主阅读器底色（示意）
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0E9DB),
        foregroundColor: const Color(0xFF4E4738),
        elevation: 0,
        title: Text(app.book?.title ?? '', style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            tooltip: I18n.of(context, 'import.title'),
            onPressed: _openImport,
            icon: const Icon(Icons.file_upload_outlined, size: 20),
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
            Column(
              children: [
                Expanded(
                  child: chapter == null
                      ? Center(
                          child: Text(I18n.of(context, 'recap.none')),
                        )
                      : ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                          children: [
                            Text(
                              chapter.title.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                letterSpacing: 1.6,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ..._paragraphs(chapter.text),
                          ],
                        ),
                ),
                _bottomBar(context),
              ],
            ),
            if (_tipName != null) _tipCard(context),
            Positioned(right: 16, bottom: 84, child: _bubble(context)),
          ],
        ),
      ),
    );
  }

  /// 正文逐段渲染；每段用 GestureDetector + TextPainter 做字符级命中。
  List<Widget> _paragraphs(String text) {
    final paras = text.split('\n').where((s) => s.trim().isNotEmpty).toList();
    return [
      for (final p in paras)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _TapText(
            text: p,
            onDoubleTapChar: (index) => _onDoubleTap(p, index),
            onTapChar: (index) => _onTap(p, index),
          ),
        ),
    ];
  }

  Future<void> _onDoubleTap(String para, int index) async {
    if (index < 0 || index >= para.length) return;
    final idiom = Idioms.at(para, index);
    final word = idiom ?? para[index];
    if (PronunciationService.looksLikeIdiom(word) && app.prefs.speak) {
      PronunciationService.speak(word);
    }
    await showPinyinSheet(context, app, word);
  }

  void _onTap(String para, int index) {
    if (!app.prefs.autoTip) return;
    final name = _castNameAt(para, index);
    if (name == null) return;
    final member = app.cast.firstWhere((c) => c.name == name);
    setState(() {
      _tipName = name;
      _tipRole = member.note.isNotEmpty ? member.note : I18n.of(context, 'tip.ai');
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
      right: 16,
      bottom: 152,
      child: Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(16),
        color: cs.surfaceContainerHigh,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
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
      builder: (_) => CompanionPanel(app: app, onImport: () {
        Navigator.of(context).pop();
        _openImport();
      }),
    );
  }

  void _openImport() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ImportPage(app: app)),
    );
  }

  Widget _bottomBar(BuildContext context) {
    final book = app.book;
    final i = app.chapterIndex;
    final total = book?.chapters.length ?? 1;
    return Container(
      height: 52,
      color: const Color(0xFFF0E9DB),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          TextButton(
            onPressed: i > 0 ? () => app.step(-1) : null,
            child: Text(I18n.of(context, 'nav.prev')),
          ),
          Expanded(
            child: Text(
              '${app.progress.percent}%  ·  ${i + 1}/$total',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Color(0xFF8A8172)),
            ),
          ),
          TextButton(
            onPressed: i < total - 1 ? () => app.step(1) : null,
            child: Text(I18n.of(context, 'nav.next')),
          ),
        ],
      ),
    );
  }
}

/// 段落控件：不依赖逐字 TextSpan，用 TextPainter 把点击坐标换算成字符下标，
/// 避免大量 GestureRecognizer 带来的内存与性能问题。
class _TapText extends StatelessWidget {
  final String text;
  final ValueChanged<int> onDoubleTapChar;
  final ValueChanged<int> onTapChar;

  const _TapText({
    required this.text,
    required this.onDoubleTapChar,
    required this.onTapChar,
  });

  static const _style = TextStyle(
    fontFamily: 'serif',
    fontSize: 15,
    height: 1.95,
    color: Color(0xFF423B2D),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int indexAt(Offset local) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: _style),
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
          child: Text.rich(TextSpan(text: text, style: _style)),
        );
      },
    );
  }
}
