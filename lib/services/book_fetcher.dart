import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';
import 'book_parser.dart';

/// 网址导入。真机无 CORS 限制，可直接抓取。
/// 若目标站点有反爬（需 UA / Cookie / JS 渲染），应改为自建后端中转。
class BookFetcher {
  static Future<Book> fetchUrl(String url, {String proxyPrefix = ''}) async {
    final target = proxyPrefix.isEmpty ? url : '$proxyPrefix${Uri.encodeComponent(url)}';
    final res = await http.get(
      Uri.parse(target),
      headers: {'User-Agent': 'Mozilla/5.0 (Margin Reader)'},
    ).timeout(const Duration(seconds: 20));

    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final raw = _decode(res.bodyBytes);
    final text = BookParser.fromHtml(raw);
    if (text.trim().length < 50) {
      throw Exception('正文过短，可能被反爬拦截');
    }
    final host = Uri.parse(url).host;
    final title = BookParser.titleFromHtml(raw, host);
    return Book(
      id: 'b${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      chapters: BookParser.split(text, fallbackTitle: title),
      addedAt: DateTime.now(),
    );
  }

  static Book fromPastedText(String title, String text) => Book(
        id: 'b${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim().isEmpty ? '未命名' : title.trim(),
        chapters: BookParser.split(text, fallbackTitle: title.trim()),
        addedAt: DateTime.now(),
      );

  static String _decode(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } catch (_) {
      return latin1.decode(bytes);
    }
  }
}
