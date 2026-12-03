import 'package:flutter_tts/flutter_tts.dart';
import 'package:pinyin/pinyin.dart';

/// 读音服务：pinyin 包（离线词典）+ flutter_tts 朗读。
class PronunciationService {
  static final FlutterTts _tts = FlutterTts();
  static bool _ttsReady = false;

  static final _han = RegExp(r'[\u4e00-\u9fa5]');

  /// 返回逐字拼音，如 [{青, qīng}, ...]；失败返回空列表。
  static List<PinyinChar> lookup(String text) {
    final out = <PinyinChar>[];
    for (final c in text.split('')) {
      if (!_han.hasMatch(c)) continue;
      String py;
      try {
        py = PinyinHelper.getPinyinE(c, separator: '', format: PinyinFormat.WITH_TONE_MARK);
      } catch (_) {
        py = '';
      }
      out.add(PinyinChar(char: c, pinyin: py.trim()));
    }
    return out;
  }

  /// 整词拼音串，用于卡片主行
  static String join(List<PinyinChar> chars) => chars.map((e) => e.pinyin).join(' ');

  /// 是否像成语：4 个汉字
  static bool looksLikeIdiom(String text) =>
      text.length == 4 && text.split('').every(_han.hasMatch);

  static Future<void> speak(String text) async {
    if (text.isEmpty) return;
    if (!_ttsReady) {
      await _tts.setLanguage('zh-CN');
      await _tts.setSpeechRate(0.45);
      _ttsReady = true;
    }
    await _tts.stop();
    await _tts.speak(text);
  }
}

class PinyinChar {
  final String char;
  final String pinyin;
  const PinyinChar({required this.char, required this.pinyin});
}
