import 'package:flutter/foundation.dart';

import 'data/storage.dart';
import 'models/models.dart';
import 'services/cast_detector.dart';

/// 全局状态：课程作业用 ChangeNotifier + ListenableBuilder，够用且不引第三方状态管理。
class AppState extends ChangeNotifier {
  bool loading = true;

  Book? book;
  ReadingProgress progress =
      ReadingProgress(bookId: '', chapter: 0, percent: 0, at: DateTime.now());
  List<CastMember> cast = [];
  Prefs prefs = const Prefs();
  ModelConfig config = const ModelConfig();

  int get chapterIndex {
    final n = book?.chapters.length ?? 0;
    if (n == 0) return 0;
    return progress.chapter.clamp(0, n - 1);
  }

  Chapter? get chapter {
    final b = book;
    if (b == null || b.chapters.isEmpty) return null;
    return b.chapters[chapterIndex];
  }

  int get daysSinceRead =>
      DateTime.now().difference(progress.at).inDays.clamp(0, 9999);

  Future<void> init() async {
    progress = Storage.progress();
    cast = Storage.cast();
    prefs = Storage.prefs();
    config = Storage.config();

    final meta = await Storage.bookMeta();
    if (meta != null) {
      book = await Storage.loadBook(meta['id'] as String);
    }
    if (book == null) {
      book = _demoBook();
      await Storage.saveBook(book!);
      if (cast.isEmpty) {
        cast = [
          const CastMember(name: '沈青梧', chapter: 0),
          const CastMember(name: '沈砚', chapter: 0),
          const CastMember(name: '陆行舟', chapter: 2),
        ];
        await Storage.saveCast(cast);
      }
      progress = progress.copyWith(chapter: 2, percent: 62);
      await Storage.saveProgress(progress);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> goChapter(int index) async {
    final b = book;
    if (b == null || b.chapters.isEmpty) return;
    final i = index.clamp(0, b.chapters.length - 1);
    progress = progress.copyWith(
      chapter: i,
      percent: ((i + 1) / b.chapters.length * 100).round(),
      at: DateTime.now(),
    );
    await Storage.saveProgress(progress);
    notifyListeners();
  }

  Future<void> step(int delta) => goChapter(chapterIndex + delta);

  Future<void> addCast(String name) async {
    if (name.isEmpty || cast.any((c) => c.name == name)) return;
    cast = [...cast, CastMember(name: name, chapter: chapterIndex)];
    await Storage.saveCast(cast);
    notifyListeners();
  }

  Future<void> updateCastNote(String name, String note) async {
    cast = cast
        .map((c) => c.name == name ? c.copyWith(note: note) : c)
        .toList();
    await Storage.saveCast(cast);
    notifyListeners();
  }

  Future<void> markSeen(String name) async {
    if (prefs.seen.contains(name)) return;
    prefs = prefs.copyWith(seen: [...prefs.seen, name]);
    await Storage.savePrefs(prefs);
    notifyListeners();
  }

  bool isSeen(String name) => prefs.seen.contains(name);

  Future<void> setLang(String lang) async {
    prefs = prefs.copyWith(lang: lang);
    await Storage.savePrefs(prefs);
    notifyListeners();
  }

  Future<void> toggleAutoTip() async {
    prefs = prefs.copyWith(autoTip: !prefs.autoTip);
    await Storage.savePrefs(prefs);
    notifyListeners();
  }

  Future<void> toggleSpeak() async {
    prefs = prefs.copyWith(speak: !prefs.speak);
    await Storage.savePrefs(prefs);
    notifyListeners();
  }

  Future<void> saveConfig(ModelConfig v) async {
    config = v;
    await Storage.saveConfig(v);
    notifyListeners();
  }

  /// 导入：写库 + 重建人物 + 进度归零
  Future<void> importBook(Book b) async {
    await Storage.saveBook(b);
    book = b;

    final sample = b.chapters.take(6).map((c) => c.text).join(' ');
    cast = CastDetector.detect(sample).map((c) {
      return CastMember(
        name: c.name,
        chapter: CastDetector.firstChapter(b.chapters, c.name),
        auto: true,
      );
    }).toList();
    await Storage.saveCast(cast);

    prefs = prefs.copyWith(seen: []);
    await Storage.savePrefs(prefs);

    progress = ReadingProgress(
      bookId: b.id,
      chapter: 0,
      percent: b.chapters.isEmpty ? 0 : (100 / b.chapters.length).round(),
      at: DateTime.now(),
    );
    await Storage.saveProgress(progress);
    notifyListeners();
  }

  Future<void> clearAll() async {
    await Storage.clearAll();
    book = _demoBook();
    cast = [];
    prefs = prefs.copyWith(seen: [], autoTip: true);
    progress = ReadingProgress(
      bookId: book!.id,
      chapter: 0,
      percent: 0,
      at: DateTime.now(),
    );
    await Storage.saveBook(book!);
    await Storage.saveCast(cast);
    await Storage.savePrefs(prefs);
    await Storage.saveProgress(progress);
    notifyListeners();
  }

  Book _demoBook() => Book(
        id: 'demo',
        title: '山海长歌',
        addedAt: DateTime.now(),
        chapters: const [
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
        ],
      );
}
