# 伴读 · Margin

> 一款为长篇小说读者做的「防剧透」阅读辅助 App。
> 自带阅读器 + 悬浮式伴读气泡：只告诉你**已经读到的地方**该知道的事。

Flutter 3.47 / Dart 3.13 · Material 3 · Android / iOS

---

## 为什么做这个

读长篇小说最难受的三件事：

1. 隔了几天再打开，忘了上一章谁在干什么，往前翻又容易被剧透；
2. 人物太多，看到名字想不起来「这人是谁的哥哥」，网上搜一下就被剧透一脸；
3. 遇到生僻字、成语只能退出去查，回来又找不到位置。

伴读把这三件事收进一个悬浮气泡里，并且**所有信息都按当前阅读进度裁剪**——没读到的地方一律不显示，从机制上杜绝剧透。

---

## 功能

| 功能 | 说明 |
| --- | --- |
| 本地导入 | 支持 `.txt` 与粘贴正文，自动识别 UTF-8 / GBK，按「第X章」切分 |
| 防剧透回顾 | 隔 ≥3 天打开时提示回顾；只取上一章末尾 + 已出场人物 |
| 人物轻提示 | 单击正文人名 → 3 秒气泡显示身份备注；本章首见标「新人物」 |
| 人物表 | 只列截至本章已出场的人物，可手动补一句备注（如「女主」「A 的哥哥」） |
| 双击查读音 | 双击任意字或四字成语 → 带声调拼音 + 逐字拼音 + 朗读 |
| 阅读设置 | 字号 4 档；浅色 / 深色 / 跟随系统 |
| 真实进度 | 按滚动位置换算全书百分比，退出重进不丢 |

---

## 屏幕与形态

**iOS 不允许第三方 App 绘制在其他 App 之上**，因此本产品的形态是：

| 平台 | 形态 |
| --- | --- |
| iOS / Android | 独立阅读器 + **应用内**悬浮气泡（气泡只在自家 App 内可见） |
| Android（后续） | 可扩展为系统级浮窗，需 `SYSTEM_ALERT_WINDOW` + 前台 Service |

早期基于浏览器原型的「叠在别的阅读平台上的小浮窗」在 iOS 上不可实现，已按平台现实收敛。

---

## 技术栈

| 用途 | 方案 |
| --- | --- |
| 界面 | Flutter Material 3，`ColorScheme.fromSeed(Color(0xFF6750A4))` |
| 状态 | `ChangeNotifier` + `ListenableBuilder`，不引第三方状态管理 |
| 小说正文 | `sqflite`（长篇小说几十万字，Preferences 存不下） |
| 进度 / 人物 / 偏好 | `shared_preferences` |
| API Key | `flutter_secure_storage`（iOS Keychain / Android EncryptedSharedPreferences） |
| 拼音 | `pinyin` 包，离线词典 |
| 朗读 | `flutter_tts`（`zh-CN`，rate 0.45） |
| 文件导入 | `file_picker` + `fast_gbk` |
| 中英双语 | 自建字典 + `flutter_localizations` delegate |

---

## 目录结构

```
lib/
├── main.dart                  # 入口：Storage.init → MaterialApp（locale / themeMode）
├── app_state.dart             # 全局状态：书、进度、人物、偏好、模型配置
├── theme.dart                 # M3 明暗主题
├── i18n.dart                  # 中英字典
├── models/models.dart         # Book / Chapter / CastMember / ReadingProgress / Prefs
├── data/storage.dart          # 三层存储：Preferences / 安全存储 / sqflite
├── services/
│   ├── book_parser.dart       # 清洗正文、按章节切分
│   ├── book_fetcher.dart      # 编码识别（UTF-8 → GBK → latin1）
│   ├── cast_detector.dart     # 纯规则人名识别
│   ├── pronunciation_service.dart  # 拼音 + TTS
│   └── idioms.dart            # 内置成语表（30 条，演示用）
├── pages/
│   ├── reader_page.dart       # 阅读器：正文命中、轻提示、阅读设置、进度
│   ├── import_page.dart       # 文件 / 粘贴导入
│   └── settings_page.dart     # 语言、开关、模型配置、存储、清空
└── widgets/
    ├── companion_panel.dart   # 伴读面板：回顾 / 人物 / 目录
    └── pinyin_sheet.dart      # 读音卡
```

---

## 运行

```bash
flutter pub get
flutter run            # 连接真机或启动模拟器
```

检查与测试：

```bash
flutter analyze        # 应为 No issues found
flutter test           # 7 个用例
```

---

## 数据存储

| 层 | 内容 | 键 / 表 |
| --- | --- | --- |
| `shared_preferences` | 进度、人物、偏好 | `margin.progress` / `margin.cast` / `margin.prefs` / `margin.bookMeta` |
| `flutter_secure_storage` | 模型配置（含 Key） | `margin.baseUrl` / `margin.apiKey` / `margin.modelId` |
| `sqflite` | 章节正文 | 表 `chapters(bookId, idx, title, text)` |

**所有内容只存在本机，不上传服务器。** 设置页提供「清空全部数据」。

---

## 已知限制

- **只支持单本书**：导入新书会替换当前书（有二次确认），暂无书架。
- **人名识别是纯规则**：2–3 字候选 + 词频阈值 + 停用词过滤，**会误判**，靠手动备注兜底。
- **成语表只有 30 条**：未命中的双击只查单字。
- **多音字按默认读音**：姓氏等特殊读音（如「沈」作姓）可能不准。
- **不含任何正文内容**：示例书仅用于演示，「示例 · 山海长歌」为虚构内容。
- **不做网址抓取**：版权与审核风险不可控，只处理用户自己的文件。

---

## 上架说明

已为 App Store 做的准备：

- 独立阅读器形态，满足 4.2 最低功能；
- 移除 UGC 讨论区，无举报/审核负担；
- 移除网址抓取，规避 5.2 版权风险；
- API Key 进 Keychain，不进明文、不进安装包；
- 不申请 INTERNET / 定位 / 相册等权限；
- `Info.plist`：显示名「伴读」、`CFBundleLocalizations = [zh-Hans, en]`、iPhone 仅竖屏、`ITSAppUsesNonExemptEncryption = false`。

仍需自行完成：Mac + Xcode、Apple 开发者账号、Bundle ID、图标与截图、隐私政策 URL、App 隐私标签。

---

## 许可

课程项目，仅供学习交流。导入内容请确保你拥有合法阅读权。
