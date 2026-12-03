import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

/// 存储分层：
/// - SharedPreferences：进度、人物、偏好（小、需同步读）
/// - flutter_secure_storage：API Key 等敏感配置（Keychain / EncryptedSharedPreferences）
/// - sqflite：章节正文（大，Preferences 存不下长篇小说）
class Storage {
  Storage._();

  static const _kBookMeta = 'margin.bookMeta';
  static const _kProgress = 'margin.progress';
  static const _kCast = 'margin.cast';
  static const _kPrefs = 'margin.prefs';

  static late SharedPreferences _p;
  static const _sec = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static Database? _db;

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    _db = await _openDb();
  }

  /// 截图脚本用：测试环境没有 sqflite，只注入 Preferences 即可读设置页数据。
  @visibleForTesting
  static void debugSetPrefs(SharedPreferences p) => _p = p;

  static Future<Database> _openDb() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'margin_books.db'),
      version: 1,
      onCreate: (db, v) async {
        await db.execute('''
          CREATE TABLE chapters(
            bookId TEXT NOT NULL,
            idx INTEGER NOT NULL,
            title TEXT NOT NULL,
            text TEXT NOT NULL,
            PRIMARY KEY(bookId, idx)
          )
        ''');
      },
    );
  }

  // ---------- 书 ----------
  static Future<void> saveBook(Book book) async {
    final db = _db!;
    await db.transaction((txn) async {
      await txn.delete('chapters', where: 'bookId = ?', whereArgs: [book.id]);
      final batch = txn.batch();
      for (final c in book.chapters) {
        batch.insert('chapters', {
          'bookId': book.id,
          'idx': c.index,
          'title': c.title,
          'text': c.text,
        });
      }
      await batch.commit(noResult: true);
    });
    await _p.setString(_kBookMeta, jsonEncode(book.toMeta()));
  }

  static Future<Map<String, Object?>?> bookMeta() async {
    final s = _p.getString(_kBookMeta);
    if (s == null) return null;
    return jsonDecode(s) as Map<String, Object?>;
  }

  static Future<Book?> loadBook(String id) async {
    final meta = await bookMeta();
    if (meta == null || meta['id'] != id) return null;
    final db = _db!;
    final rows = await db.query(
      'chapters',
      where: 'bookId = ?',
      whereArgs: [id],
      orderBy: 'idx ASC',
    );
    if (rows.isEmpty) return null;
    return Book(
      id: id,
      title: (meta['title'] as String?) ?? '',
      addedAt: DateTime.tryParse((meta['addedAt'] as String?) ?? '') ?? DateTime.now(),
      chapters: rows.map(Chapter.fromMap).toList(),
    );
  }

  static Future<int> chapterRowCount() async =>
      Sqflite.firstIntValue(await _db!.rawQuery('SELECT COUNT(*) FROM chapters')) ?? 0;

  // ---------- 进度 ----------
  static ReadingProgress progress() {
    final s = _p.getString(_kProgress);
    if (s == null) {
      return ReadingProgress(bookId: '', chapter: 0, percent: 0, at: DateTime.now());
    }
    return ReadingProgress.fromMap(jsonDecode(s) as Map<String, Object?>);
  }

  static Future<void> saveProgress(ReadingProgress v) =>
      _p.setString(_kProgress, jsonEncode(v.toMap()));

  // ---------- 人物 ----------
  static List<CastMember> cast() {
    final s = _p.getString(_kCast);
    if (s == null) return [];
    return (jsonDecode(s) as List)
        .map((e) => CastMember.fromMap(e as Map<String, Object?>))
        .toList();
  }

  static Future<void> saveCast(List<CastMember> v) =>
      _p.setString(_kCast, jsonEncode(v.map((e) => e.toMap()).toList()));

  // ---------- 偏好 ----------
  static Prefs prefs() {
    final s = _p.getString(_kPrefs);
    if (s == null) return const Prefs();
    return Prefs.fromMap(jsonDecode(s) as Map<String, Object?>);
  }

  static Future<void> savePrefs(Prefs v) =>
      _p.setString(_kPrefs, jsonEncode(v.toMap()));

  // ---------- 模型配置（Key 放安全存储，不进明文 Preferences） ----------
  static Future<ModelConfig> config() async {
    final base = await _sec.read(key: 'margin.baseUrl');
    final key = await _sec.read(key: 'margin.apiKey');
    final model = await _sec.read(key: 'margin.modelId');
    const def = ModelConfig();
    return ModelConfig(
      baseUrl: base ?? def.baseUrl,
      apiKey: key ?? '',
      modelId: model ?? def.modelId,
    );
  }

  static Future<void> saveConfig(ModelConfig v) async {
    await _sec.write(key: 'margin.baseUrl', value: v.baseUrl);
    await _sec.write(key: 'margin.apiKey', value: v.apiKey);
    await _sec.write(key: 'margin.modelId', value: v.modelId);
  }

  // ---------- 清空 ----------
  static Future<void> clearAll() async {
    await _db!.delete('chapters');
    for (final k in [_kBookMeta, _kProgress, _kCast, _kPrefs]) {
      await _p.remove(k);
    }
    await _sec.delete(key: 'margin.baseUrl');
    await _sec.delete(key: 'margin.apiKey');
    await _sec.delete(key: 'margin.modelId');
  }

  /// 偏好类数据实际占用字节数（按 UTF-8 计，之前按字符数统计不准）
  static int prefsBytes() => [
        _kBookMeta,
        _kProgress,
        _kCast,
        _kPrefs,
      ].fold<int>(
        0,
        (sum, k) => sum + utf8.encode(_p.getString(k) ?? '').length,
      );
}
