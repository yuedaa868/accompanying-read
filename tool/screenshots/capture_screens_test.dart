// 界面截图脚本：用 flutter test 的渲染能力把每个界面导出成 PNG。
//
// 运行方式（在 margin_reader 目录下）：
//   flutter test tool/screenshots/capture_screens_test.dart
// 输出目录：docs/screenshots/
//
// 放在 tool/ 而不是 test/：它依赖 Windows 系统字体 + Flutter SDK 里的图标字体，
// 并且会写文件，不适合参与常规 flutter test。
// 因为不在 test/ 目录，analyzer 不把它当测试，测试专用 API 需要显式放行。
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:margin_reader/app_state.dart';
import 'package:margin_reader/data/storage.dart';
import 'package:margin_reader/models/models.dart';
import 'package:margin_reader/pages/import_page.dart';
import 'package:margin_reader/pages/reader_page.dart';
import 'package:margin_reader/pages/settings_page.dart';
import 'package:margin_reader/theme.dart';
import 'package:margin_reader/widgets/pinyin_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 与 iPhone 13 mini / SE3 同尺寸的逻辑画布
const _canvas = Size(375, 812);
const _outDir = 'docs/screenshots';

/// 系统中文字体（等线）与 Flutter SDK 自带的 Material 图标字体
const _cnFont = r'C:\Windows\Fonts\Deng.ttf';
const _iconFont =
    r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf';

Future<ByteData> _read(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.sublistView(bytes);
}

/// 主题与 AppTheme 完全一致，只额外指定字体，否则测试环境里的中文会渲染成方块
ThemeData _theme(Brightness brightness) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppTheme.seed,
        brightness: brightness,
      ),
      fontFamily: 'Deng',
    );

const _chapters = [
  Chapter(
    index: 0,
    title: '第 9 章 · 丹炉',
    text: '丹炉的火烧了整整一夜，沈砚守在炉前，眼底全是血丝。\n'
        '沈青梧端着一碗凉透的汤药走进来，放在他手边，没有说话。\n'
        '“这颗丹药，我是给母亲炼的。”沈砚说，“你别拦我。”\n'
        '“母亲已经不在了。”她说。\n'
        '炉盖“当”地落在地上，药香混着焦味散开。兄妹二人第一次吵到说不出话。',
  ),
  Chapter(
    index: 1,
    title: '第 10 章 · 夜雨',
    text: '那夜下着雨，沈青梧收拾了一个小包袱，从后门走了。\n'
        '她带走的东西不多：两件换洗衣裳，一柄旧伞，还有母亲留下的半枚断玉。\n'
        '沈砚站在廊下，没有拦，也没有喊。\n'
        '雨声把一切都盖住了。',
  ),
  Chapter(
    index: 2,
    title: '第 11 章 · 断玉',
    text: '药庐的檐角挂着半盏残灯，沈青梧在门口站了很久，掌心的玉牌已经被体温熨得发凉。\n'
        '“你还是来了。”陆行舟从廊下走出来，袖口沾着碾碎的青黛。\n'
        '她没答话，只把那半枚断玉递了过去。灯影一晃，断面上的纹路像是活的。\n'
        '“你哥当年也拿过这个来。”他说，“只是他没敢问出口。”',
  ),
  Chapter(
    index: 3,
    title: '第 12 章 · 青黛',
    text: '陆行舟把断玉放在灯下，断面上浮出一层极浅的青纹。\n'
        '“这不是药纹。”沈青梧听见自己的声音在抖，“这是……家纹？”\n'
        '“你母亲临走前，把另一半留在了这里。”他没有看她，只看玉。\n'
        '沈青梧小心翼翼地把断玉翻过来，背面刻着一个极小的“梧”字。\n'
        '灯芯爆了一下。她忽然明白，母亲留给她的从来不是药方。',
  ),
  Chapter(index: 4, title: '第 13 章 · 药庐', text: '药庐的门在身后合上。'),
  Chapter(index: 5, title: '第 14 章 · 家纹', text: '青纹在灯下缓缓散开。'),
  Chapter(index: 6, title: '第 15 章 · 旧信', text: '信纸已经脆了。'),
  Chapter(index: 7, title: '第 16 章 · 归途', text: '她终于走回了那条巷子。'),
];

final _book = Book(
  id: 'demo',
  title: '山海长歌',
  addedAt: DateTime(2026, 11, 20),
  chapters: _chapters,
);

const _cast = [
  CastMember(name: '沈砚', chapter: 0, note: '沈家长子，为救母亲炼制丹药'),
  CastMember(name: '沈青梧', chapter: 0, note: '沈砚的妹妹，话少心细'),
  CastMember(name: '沈母', chapter: 0, auto: true),
  CastMember(name: '陆行舟', chapter: 3, note: '药庐主人，与沈家是旧识'),
];

AppState _state({double fontScale = 1.0}) => AppState()
  ..loading = false
  ..book = _book
  ..cast = _cast
  // seen 预先放好要点击的人名，避免截图时触发落盘
  ..prefs = Prefs(seen: const ['陆行舟'], fontScale: fontScale, themeMode: 'light')
  ..progress = ReadingProgress(
    bookId: 'demo',
    chapter: 3,
    percent: 42,
    at: DateTime.now().subtract(const Duration(days: 5)),
  );

Future<GlobalKey> _pump(
  WidgetTester tester,
  Widget home, {
  Brightness brightness = Brightness.light,
  String lang = 'zh',
  bool push = false,
}) async {
  final key = GlobalKey();
  await tester.binding.setSurfaceSize(_canvas);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode:
            brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        locale: Locale(lang),
        supportedLocales: const [Locale('zh'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: push ? const Scaffold() : home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  // 二级页按真实入口 push，截图里才会有返回箭头
  if (push) {
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => home)));
    await tester.pumpAndSettle();
  }
  return key;
}

/// 把画布导出为 2 倍图，写入 docs/screenshots/
Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  File('$_outDir/$name.png').writeAsBytesSync(bytes!);
}

/// 测试环境默认把 elevation 阴影画成黑色硬边；截图期间关掉，结束前必须还原，
/// 否则 flutter_test 的 debugAssertAllPaintingVarsUnset 会报错。
Future<void> _realShadows(Future<void> Function() body) async {
  debugDisableShadows = false;
  try {
    await body();
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader('Deng')..addFont(_read(_cnFont))).load();
    await (FontLoader('MaterialIcons')..addFont(_read(_iconFont))).load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Storage.debugSetPrefs(await SharedPreferences.getInstance());
    Directory(_outDir).createSync(recursive: true);
  });

  testWidgets('01 阅读页 · 浅色 + 续读回顾提示', (tester) {
    return _realShadows(() async {
      final k = await _pump(tester, ReaderPage(app: _state()));
      await _capture(tester, k, '01-reader');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('02 阅读页 · 单击人名轻提示', (tester) {
    return _realShadows(() async {
      final k = await _pump(tester, ReaderPage(app: _state()));
      // 先关掉顶部回顾条，让提示卡更清楚
      await tester.tap(find.text('直接读'));
      await tester.pumpAndSettle();

      final para = find.textContaining('陆行舟把断玉放在灯下');
      await tester.tapAt(tester.getTopLeft(para) + const Offset(12, 10));
      // 单击要等双击判定超时才触发
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      await _capture(tester, k, '02-reader-tip');
      // 让 3 秒自动收起的定时器跑完，避免测试结束时仍有 Timer
      await tester.pump(const Duration(seconds: 4));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('03 阅读页 · 深色主题', (tester) {
    return _realShadows(() async {
      final k = await _pump(
        tester,
        ReaderPage(app: _state()),
        brightness: Brightness.dark,
      );
      await _capture(tester, k, '03-reader-dark');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('04-06 伴读面板 · 回顾 / 人物 / 目录', (tester) {
    return _realShadows(() async {
      final k = await _pump(tester, ReaderPage(app: _state()));
      await tester.tap(find.text('伴').first);
      await tester.pumpAndSettle();
      await _capture(tester, k, '04-panel-recap');

      await tester.tap(find.text('人物'));
      await tester.pumpAndSettle();
      await _capture(tester, k, '05-panel-people');

      await tester.tap(find.text('目录'));
      await tester.pumpAndSettle();
      await _capture(tester, k, '06-panel-toc');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('07 双击成语 · 读音卡', (tester) {
    return _realShadows(() async {
      final app = _state();
      final k = await _pump(tester, ReaderPage(app: app));
      final ctx = tester.element(find.byType(ReaderPage));
      unawaited(showPinyinSheet(ctx, app, '小心翼翼'));
      await tester.pumpAndSettle();
      await _capture(tester, k, '07-pinyin');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('08 阅读设置面板', (tester) {
    return _realShadows(() async {
      final k = await _pump(tester, ReaderPage(app: _state()));
      await tester.tap(find.byIcon(Icons.text_fields));
      await tester.pumpAndSettle();
      await _capture(tester, k, '08-reader-settings');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('09-11 导入页 · 文件 / 粘贴 / 预览', (tester) {
    return _realShadows(() async {
      final k = await _pump(tester, ImportPage(app: _state()), push: true);
      await _capture(tester, k, '09-import-file');

      await tester.tap(find.text('粘贴正文'));
      await tester.pumpAndSettle();
      await _capture(tester, k, '10-import-paste');

      await tester.enterText(find.byType(TextField).at(0), '山海长歌');
      await tester.enterText(
        find.byType(TextField).at(1),
        '第一章 丹炉\n丹炉的火烧了整整一夜，沈砚守在炉前。\n'
        '第二章 夜雨\n那夜下着雨，沈青梧从后门走了。',
      );
      await tester.tap(find.text('解析并导入'));
      await tester.pumpAndSettle();
      await _capture(tester, k, '11-import-preview');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('12 设置页', (tester) {
    return _realShadows(() async {
      final k = await _pump(tester, SettingsPage(app: _state()), push: true);
      await _capture(tester, k, '12-settings');
      // 滑到底部，把「清空全部数据」和版本号也拍进去
      await tester.drag(find.byType(ListView), const Offset(0, -420));
      await tester.pumpAndSettle();
      await _capture(tester, k, '13-settings-bottom');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('14 英文界面', (tester) {
    return _realShadows(() async {
      final app = _state();
      app.prefs = app.prefs.copyWith(lang: 'en');
      final k = await _pump(tester, ReaderPage(app: app), lang: 'en');
      await _capture(tester, k, '14-reader-en');
      expect(tester.takeException(), isNull);
    });
  });
}
