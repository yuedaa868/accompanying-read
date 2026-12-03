import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:margin_reader/app_state.dart';
import 'package:margin_reader/models/models.dart';
import 'package:margin_reader/pages/reader_page.dart';
import 'package:margin_reader/theme.dart';

/// 冒烟测试：不走 Storage，直接构造状态，确认阅读页能正常构建且关键元素在位。
/// 不点击正文，避免触发 flutter_tts 插件（测试环境无原生实现）。
void main() {
  testWidgets('阅读页正常渲染：章节标题、正文、浮窗气泡、进度', (tester) async {
    final app = AppState()
      ..loading = false
      ..book = Book(
        id: 'test',
        title: '测试书',
        addedAt: DateTime.now(),
        chapters: const [
          Chapter(index: 0, title: '第 1 章 · 开端', text: '沈青梧端着一碗汤药走进来。\n沈砚没有说话。'),
          Chapter(index: 1, title: '第 2 章 · 夜雨', text: '雨声把一切都盖住了。'),
        ],
      )
      ..cast = const [CastMember(name: '沈青梧', chapter: 0)]
      ..progress = ReadingProgress(
        bookId: 'test',
        chapter: 0,
        percent: 0,
        at: DateTime.now(),
      );

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('zh'),
      supportedLocales: const [Locale('zh')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ReaderPage(app: app),
    ));
    await tester.pumpAndSettle();

    expect(find.text('第 1 章 · 开端'), findsOneWidget);
    expect(find.text('测试书'), findsOneWidget);
    expect(find.textContaining('沈青梧'), findsWidgets);
    // 伴读气泡文案
    expect(find.text('伴'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('深色主题下阅读页不抛异常', (tester) async {
    final app = AppState()
      ..loading = false
      ..book = Book(
        id: 'test',
        title: '测试书',
        addedAt: DateTime.now(),
        chapters: const [
          Chapter(index: 0, title: '第 1 章', text: '正文。'),
        ],
      )
      ..progress = ReadingProgress(
        bookId: 'test',
        chapter: 0,
        percent: 0,
        at: DateTime.now(),
      );

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('zh'),
      supportedLocales: const [Locale('zh')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ReaderPage(app: app),
    ));
    await tester.pumpAndSettle();

    expect(find.text('第 1 章'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
