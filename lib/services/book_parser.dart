import 'package:html/parser.dart' as html_parser;

import '../models/models.dart';

/// 文本清洗 + 章节切分（与 HTML 原型同规则，便于行为一致）。
class BookParser {
  static final _chapterRe = RegExp(
    r'^(第\s*[零一二三四五六七八九十百千两0-9]{1,12}\s*[章回节卷]|Chapter\s+[0-9IVXLC]+)[^\n]{0,36}$',
    caseSensitive: false,
  );

  /// 从网页 HTML 取正文纯文本
  static String fromHtml(String raw) {
    final doc = html_parser.parse(raw);
    doc.querySelectorAll('script, style, noscript').forEach((e) => e.remove());
    final text = doc.body?.text ?? doc.documentElement?.text ?? '';
    return text.replaceAll(RegExp(r'[ \t\u3000]+'), ' ').replaceAll(RegExp(r'\n{3,}'), '\n\n');
  }

  static String titleFromHtml(String raw, String fallback) {
    final doc = html_parser.parse(raw);
    final t = doc.querySelector('title')?.text.trim();
    return (t == null || t.isEmpty) ? fallback : t;
  }

  /// 按「第X章」切分；无标记时整篇一章，过长再按 2000 字均分。
  static List<Chapter> split(String text, {String fallbackTitle = ''}) {
    final out = <Chapter>[];
    final buf = StringBuffer();
    String? current;

    void flush() {
      final body = buf.toString().trim();
      if (body.isNotEmpty) {
        out.add(Chapter(index: out.length, title: current ?? fallbackTitle, text: body));
      }
      buf.clear();
    }

    for (final rawLine in text.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (_chapterRe.hasMatch(line)) {
        flush();
        current = line.replaceAll(RegExp(r'\s+'), ' ');
      } else {
        if (current == null && out.isEmpty && buf.isEmpty) current = fallbackTitle;
        buf.writeln(line);
      }
    }
    flush();

    if (out.isEmpty && text.trim().isNotEmpty) {
      return _chunk(text.trim(), fallbackTitle);
    }
    return _chunkIfHuge(out);
  }

  static List<Chapter> _chunkIfHuge(List<Chapter> chs) {
    if (chs.length != 1 || chs.first.text.length <= 2600) return chs;
    return _chunk(chs.first.text, chs.first.title);
  }

  /// 无章节标记的长文本：按 2000 字切段
  static List<Chapter> _chunk(String text, String title) {
    const size = 2000;
    final out = <Chapter>[];
    for (var i = 0; i < text.length; i += size) {
      final end = (i + size < text.length) ? i + size : text.length;
      final part = text.substring(i, end);
      out.add(Chapter(
        index: out.length,
        title: '$title 第 ${out.length + 1} 节',
        text: part,
      ));
    }
    return out;
  }
}
