import 'package:flutter/material.dart';

class SongListTile extends StatelessWidget {
  const SongListTile({
    super.key,
    required this.id,
    required this.title,
    required this.preview,
    required this.onTap,
    this.language,
    this.hasVideo = false,
    this.isNew = false,
    this.searchResult = false,
  });

  final String? language;
  final int id;
  final String title;
  final String preview;
  final VoidCallback onTap;
  final bool hasVideo;
  final bool isNew;
  final bool searchResult;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final excerpt = preview
        .trim()
        .replaceAllMapped(RegExp(r'([*_])([^*_\n]+)\1'), (match) => match[2]!);
    final numberWidth = MediaQuery.textScalerOf(context).scale(14) * 2.4;
    final titleStyle = theme.textTheme.titleMedium!.copyWith(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      height: 1.28,
    );
    final previewStyle = theme.textTheme.bodyMedium!.copyWith(
      color: colors.onSurfaceVariant,
      height: 1.4,
    );

    Widget line(String value, TextStyle style, int lines) {
      if (!searchResult || !value.contains('[')) {
        return Text(value,
            style: style, maxLines: lines, overflow: TextOverflow.ellipsis);
      }
      // SQLite opens hits with '['. Preserve literal tags such as [Verse 1].
      final source = value.trim().replaceAll(RegExp(r'\s+'), ' ');
      final tokens = RegExp(r'\[[^\[\]]*\]|\[([^\s\[\]]+)');
      final highlight =
          TextStyle(color: colors.primary, fontWeight: FontWeight.bold);
      final spans = <TextSpan>[];
      var start = 0;
      for (final match in tokens.allMatches(source)) {
        final hit = match.group(1);
        if (hit == null) continue;
        spans.add(TextSpan(text: source.substring(start, match.start)));
        spans.add(TextSpan(text: hit, style: highlight));
        start = match.end;
      }
      spans.add(TextSpan(text: source.substring(start)));
      return Text.rich(
        TextSpan(children: spans),
        style: style,
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
      );
    }

    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                SizedBox(
                  width: numberWidth,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('$id',
                            style: theme.textTheme.titleSmall!.copyWith(
                              color: colors.onSurfaceVariant,
                            )),
                        if (language != null)
                          Text(language!.toUpperCase(),
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(color: colors.primary)),
                      ]),
                      if (isNew)
                        PositionedDirectional(
                          top: -5,
                          end: -2,
                          child:
                              Icon(Icons.circle, size: 8, color: colors.error),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      line(title.trim(), titleStyle, 2),
                      if (excerpt.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        line(excerpt, previewStyle, searchResult ? 4 : 2),
                      ],
                    ],
                  ),
                ),
                if (hasVideo) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.videocam_outlined, color: colors.onSurfaceVariant),
                ],
              ],
            ),
          ),
          Divider(
              height: 1,
              thickness: 0.6,
              indent: numberWidth + 28,
              endIndent: 16),
        ],
      ),
    );
  }
}
