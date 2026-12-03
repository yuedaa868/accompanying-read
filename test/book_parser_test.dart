import 'package:flutter_test/flutter_test.dart';
import 'package:margin_reader/services/book_parser.dart';

void main() {
  group('BookParser.split', () {
    test('按「第X章」切分', () {
      const text = '第一章 开端\n正文一。\n第二章 转折\n正文二。';
      final chapters = BookParser.split(text, fallbackTitle: '测试书');
      expect(chapters.length, 2);
      expect(chapters[0].title, '第一章 开端');
      expect(chapters[1].text.contains('正文二'), true);
    });

    test('无章节标记时作为一章', () {
      final chapters = BookParser.split('只有一段没有章节标记的正文。', fallbackTitle: '短篇');
      expect(chapters.length, 1);
      expect(chapters.first.title, '短篇');
    });

    test('章节下标连续', () {
      const text = '第1章 A\na\n第2章 B\nb\n第3章 C\nc';
      final chapters = BookParser.split(text);
      for (var i = 0; i < chapters.length; i++) {
        expect(chapters[i].index, i);
      }
    });
  });
}
