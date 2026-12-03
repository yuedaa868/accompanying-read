import 'dart:convert';
import 'dart:io';

import 'package:fast_gbk/fast_gbk.dart';

import '../models/models.dart';
import 'book_parser.dart';

/// 本地导入：粘贴文本 / TXT 文件。
/// 去掉了网址抓取——上架审核（版权 5.2）与反爬都不可控，版权红线只留「用户自己的文件」。
class BookFetcher {
  /// 文件字节 → 解码：优先 UTF-8，失败回退 GBK，再兜底 latin1。
  static String decodeBytes(List<int> bytes) {
    try {
      return utf8.decode(bytes, allowMalformed: false);
    } on FormatException {
      try {
        return gbk.decode(bytes);
      } catch (_) {
        return latin1.decode(bytes, allowInvalid: true);
      }
    }
  }

  /// 读取 TXT 文件（超时保护：过大文件直接报错提示，避免卡死 UI）
  static Future<String> readTxt(File f) async {
    final stat = await f.stat();
    if (stat.size > 20 * 1024 * 1024) {
      throw Exception('文件过大（> 20MB），请拆分后导入');
    }
    final bytes = await f.readAsBytes();
    final text = decodeBytes(bytes);
    if (text.trim().isEmpty) {
      throw Exception('文件里没有可读的正文');
    }
    return text;
  }

  static Book fromPastedText(String title, String text) => Book(
        id: 'b${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim().isEmpty ? '未命名' : title.trim(),
        chapters: BookParser.split(text, fallbackTitle: title.trim()),
        addedAt: DateTime.now(),
      );

  static Book fromText(String title, String text) => fromPastedText(title, text);
}
