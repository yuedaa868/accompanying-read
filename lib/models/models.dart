/// 数据模型：全部可 JSON 序列化，便于本地存储与备份导出。
library;

class Chapter {
  final int index;
  final String title;
  final String text;

  const Chapter({required this.index, required this.title, required this.text});

  Map<String, Object?> toMap() => {'idx': index, 'title': title, 'text': text};

  factory Chapter.fromMap(Map<String, Object?> m) => Chapter(
        index: (m['idx'] as num).toInt(),
        title: (m['title'] as String?) ?? '',
        text: (m['text'] as String?) ?? '',
      );
}

class Book {
  final String id;
  final String title;
  final List<Chapter> chapters;
  final DateTime addedAt;

  const Book({
    required this.id,
    required this.title,
    required this.chapters,
    required this.addedAt,
  });

  int get length => chapters.length;

  Map<String, Object?> toMeta() => {
        'id': id,
        'title': title,
        'chapterCount': chapters.length,
        'addedAt': addedAt.toIso8601String(),
      };
}

class CastMember {
  final String name;
  final int chapter; // 首次出场章节下标
  final bool auto; // 是否为规则自动识别
  final String note;

  const CastMember({
    required this.name,
    required this.chapter,
    this.auto = false,
    this.note = '',
  });

  CastMember copyWith({String? note}) =>
      CastMember(name: name, chapter: chapter, auto: auto, note: note ?? this.note);

  Map<String, Object?> toMap() =>
      {'name': name, 'chapter': chapter, 'auto': auto, 'note': note};

  factory CastMember.fromMap(Map<String, Object?> m) => CastMember(
        name: m['name'] as String,
        chapter: (m['chapter'] as num).toInt(),
        auto: (m['auto'] as bool?) ?? false,
        note: (m['note'] as String?) ?? '',
      );
}

class ReadingProgress {
  final String bookId;
  final int chapter;
  final int percent;
  final DateTime at;

  const ReadingProgress({
    required this.bookId,
    required this.chapter,
    required this.percent,
    required this.at,
  });

  ReadingProgress copyWith({int? chapter, int? percent, DateTime? at}) =>
      ReadingProgress(
        bookId: bookId,
        chapter: chapter ?? this.chapter,
        percent: percent ?? this.percent,
        at: at ?? this.at,
      );

  Map<String, Object?> toMap() => {
        'bookId': bookId,
        'chapter': chapter,
        'percent': percent,
        'at': at.toIso8601String(),
      };

  factory ReadingProgress.fromMap(Map<String, Object?> m) => ReadingProgress(
        bookId: (m['bookId'] as String?) ?? '',
        chapter: (m['chapter'] as num?)?.toInt() ?? 0,
        percent: (m['percent'] as num?)?.toInt() ?? 0,
        at: DateTime.tryParse((m['at'] as String?) ?? '') ?? DateTime.now(),
      );
}

class ModelConfig {
  final String baseUrl;
  final String apiKey;
  final String modelId;

  const ModelConfig({
    this.baseUrl = 'https://apinexus.pro/v1',
    this.apiKey = '',
    this.modelId = 'gemini-3.5-flash',
  });

  Map<String, Object?> toMap() =>
      {'baseUrl': baseUrl, 'apiKey': apiKey, 'modelId': modelId};

  factory ModelConfig.fromMap(Map<String, Object?> m) => ModelConfig(
        baseUrl: (m['baseUrl'] as String?) ?? 'https://apinexus.pro/v1',
        apiKey: (m['apiKey'] as String?) ?? '',
        modelId: (m['modelId'] as String?) ?? 'gemini-3.5-flash',
      );
}

class Prefs {
  final String lang; // zh / en
  final bool autoTip;
  final bool speak;
  final List<String> seen;

  /// 正文字号倍率：0.85 / 1.0 / 1.15 / 1.3
  final double fontScale;

  /// 主题：system / light / dark
  final String themeMode;

  const Prefs({
    this.lang = 'zh',
    this.autoTip = true,
    this.speak = false,
    this.seen = const [],
    this.fontScale = 1.0,
    this.themeMode = 'system',
  });

  Prefs copyWith({
    String? lang,
    bool? autoTip,
    bool? speak,
    List<String>? seen,
    double? fontScale,
    String? themeMode,
  }) =>
      Prefs(
        lang: lang ?? this.lang,
        autoTip: autoTip ?? this.autoTip,
        speak: speak ?? this.speak,
        seen: seen ?? this.seen,
        fontScale: fontScale ?? this.fontScale,
        themeMode: themeMode ?? this.themeMode,
      );

  Map<String, Object?> toMap() => {
        'lang': lang,
        'autoTip': autoTip,
        'speak': speak,
        'seen': seen,
        'fontScale': fontScale,
        'themeMode': themeMode,
      };

  factory Prefs.fromMap(Map<String, Object?> m) => Prefs(
        lang: (m['lang'] as String?) ?? 'zh',
        autoTip: (m['autoTip'] as bool?) ?? true,
        speak: (m['speak'] as bool?) ?? false,
        seen: ((m['seen'] as List?) ?? const []).cast<String>(),
        fontScale: (m['fontScale'] as num?)?.toDouble() ?? 1.0,
        themeMode: (m['themeMode'] as String?) ?? 'system',
      );
}
