import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../services/pronunciation_service.dart';

/// 双击取词后的读音卡：整词拼音 + 逐字拼音 + 朗读 + 记为人物。
/// 用 showModalBottomSheet，符合 M3 默认（圆角 28、拖拽把手）。
Future<void> showPinyinSheet(
  BuildContext context,
  AppState app,
  String word,
) async {
  final chars = PronunciationService.lookup(word);
  if (chars.isEmpty) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(I18n.of(context, 'py.none'))));
    return;
  }

  if (app.prefs.speak) {
    PronunciationService.speak(word);
  }

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  word,
                  style: Theme.of(ctx)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                if (PronunciationService.looksLikeIdiom(word))
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: cs.tertiaryContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(I18n.of(ctx, 'py.idiom'),
                        style: TextStyle(
                            fontSize: 10, color: cs.onTertiaryContainer)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              PronunciationService.join(chars),
              style: Theme.of(ctx)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: cs.primary),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in chars)
                  Container(
                    width: 52,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Text(c.char, style: const TextStyle(fontSize: 18)),
                        const SizedBox(height: 2),
                        Text(c.pinyin,
                            style: TextStyle(fontSize: 11, color: cs.primary)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => PronunciationService.speak(word),
                  icon: const Icon(Icons.volume_up_outlined, size: 18),
                  label: Text(I18n.of(ctx, 'py.speak')),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () async {
                    final existed = app.cast.any((c) => c.name == word);
                    await app.addCast(word);
                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(ctx)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                        content: Text(I18n.of(
                          ctx,
                          existed ? 'people.exist' : 'people.added',
                          {'n': word},
                        )),
                      ));
                  },
                  icon: const Icon(Icons.person_add_alt, size: 18),
                  label: Text(I18n.of(ctx, 'py.add')),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
