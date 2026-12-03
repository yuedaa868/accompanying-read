import '../models/models.dart';

/// 人物自动识别：纯规则，不依赖大模型。
/// 思路：把文本切成连续汉字串 → 统计 2~3 字候选词频 → 停用词/虚词字黑名单过滤
/// → 去重叠取最长。准确率有限，导入后允许用户双击核对或手动补充。
class CastDetector {
  static const _stop = {
    '自己', '他们', '我们', '你们', '她们', '什么', '这个', '那个', '一个', '没有',
    '已经', '还是', '就是', '知道', '看见', '时候', '这样', '那样', '出来', '起来',
    '过去', '母亲', '父亲', '哥哥', '妹妹', '姐姐', '弟弟', '先生', '姑娘', '公子',
    '今日', '明日', '当年', '此刻', '心中', '眼中', '声音', '门口', '天下', '世上',
    '一声', '一口', '一把', '不能', '不会', '不要', '为了', '因为', '只是', '如果',
    '虽然', '然后', '于是', '所以', '但是', '而且', '不过', '一直', '轻轻', '慢慢',
    '忽然', '终于', '竟然', '居然', '不得', '怎么', '这里', '那里', '如今', '本来',
  };

  static final _bad = RegExp(r'[的了是在他她我你说道看走往来去把被让又还只都也不没要会能可很太更最这那哪谁何若则而与和跟对向从到给为以因其之乎者也乃吗呢吧啊哦呀]');

  static List<CastMember> detect(String text, {int limit = 8}) {
    final runs = text.split(RegExp(r'[^\u4e00-\u9fa5]+')).where((s) => s.length >= 2);
    final freq = <String, int>{};
    for (final run in runs) {
      for (var len = 2; len <= 3; len++) {
        for (var i = 0; i + len <= run.length; i++) {
          final g = run.substring(i, i + len);
          if (_stop.contains(g) || _bad.hasMatch(g)) continue;
          freq[g] = (freq[g] ?? 0) + 1;
        }
      }
    }
    final min = text.length > 12000 ? 5 : 3;
    final sorted = freq.entries.where((e) => e.value >= min).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final picked = <String>[];
    for (final e in sorted) {
      if (picked.any((p) => p.contains(e.key) || e.key.contains(p))) continue;
      picked.add(e.key);
      if (picked.length >= limit) break;
    }
    return picked.map((name) => CastMember(name: name, chapter: 0, auto: true)).toList();
  }

  /// 该名字首次出现在第几章（找不到返回 0）
  static int firstChapter(List<Chapter> chapters, String name) {
    for (var i = 0; i < chapters.length; i++) {
      if (chapters[i].text.contains(name)) return i;
    }
    return 0;
  }
}
