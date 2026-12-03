import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'data/storage.dart';
import 'pages/reader_page.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Storage.init();
  runApp(const MarginApp());
}

/// 语言通过 locale 下发，页面用 I18n.of(context, key) 取值。
class MarginApp extends StatefulWidget {
  const MarginApp({super.key});

  @override
  State<MarginApp> createState() => _MarginAppState();
}

class _MarginAppState extends State<MarginApp> {
  final AppState _app = AppState();

  @override
  void initState() {
    super.initState();
    _app.addListener(_onChange);
    _app.init();
  }

  void _onChange() => setState(() {});

  @override
  void dispose() {
    _app.removeListener(_onChange);
    _app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_app.loading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Margin',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (_app.prefs.themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      locale: Locale(_app.prefs.lang),
      supportedLocales: const [Locale('zh'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ReaderPage(app: _app),
    );
  }
}
