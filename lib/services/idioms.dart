/// 内置常用成语表（课程演示用的小样本）。
/// 真实产品应接入成语词典（如 CC-CEDICT / 现代汉语词典数据），
/// 这里只用于演示「双击成语时整条给出拼音」的交互。
library;

class Idioms {
  static const Map<String, String> _lib = {
    '画蛇添足': '多此一举',
    '守株待兔': '死守经验',
    '杯弓蛇影': '疑神疑鬼',
    '掩耳盗铃': '自欺欺人',
    '刻舟求剑': '不知变通',
    '亡羊补牢': '及时补救',
    '井底之蛙': '见识短浅',
    '对牛弹琴': '白费口舌',
    '塞翁失马': '祸福相依',
    '滥竽充数': '以次充好',
    '望梅止渴': '空想安慰',
    '囫囵吞枣': '不求甚解',
    '胸有成竹': '心中已有把握',
    '一箭双雕': '一举两得',
    '水滴石穿': '持之以恒',
    '雪中送炭': '及时相助',
    '锦上添花': '好上加好',
    '恍然大悟': '突然明白',
    '草木皆兵': '极度惊恐',
    '风雨同舟': '共渡难关',
    '不胫而走': '迅速传播',
    '名副其实': '名称与实质相符',
    '不屑一顾': '认为不值得一看',
    '津津有味': '很有兴趣',
    '小心翼翼': '十分谨慎',
    '随心所欲': '想怎样就怎样',
    '不知所措': '不知道怎么办',
    '无可奈何': '没有办法',
    '自言自语': '自己跟自己说话',
    '一目了然': '一眼就看清楚',
  };

  /// 找出覆盖 index 的四字成语；没有则返回 null。
  static String? at(String text, int index) {
    if (text.length < 4) return null;
    for (var start = index - 3; start <= index; start++) {
      if (start < 0 || start + 4 > text.length) continue;
      final seg = text.substring(start, start + 4);
      if (_lib.containsKey(seg)) return seg;
    }
    return null;
  }

  static String? meaning(String idiom) => _lib[idiom];
}
