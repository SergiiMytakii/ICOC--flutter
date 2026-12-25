import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class InsightActionsRow extends StatelessWidget {
  const InsightActionsRow({
    super.key,
    required this.isLiked,
    required this.isBusy,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    this.likes = 0,
    this.comments = 0,
    this.shares = 0,
    this.showCommentButton = true,
  });

  final bool isLiked;
  final bool isBusy;
  final VoidCallback? onLike;
  final VoidCallback? onComment;
  final VoidCallback? onShare;
  final int likes;
  final int comments;
  final int shares;
  final bool showCommentButton;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget action(
        IconData icon, String label, int count, VoidCallback? onPressed,
        {bool? selected}) {
      final color = selected == true ? colors.primary : colors.onSurface;
      return IconButton(
        tooltip: label,
        isSelected: selected,
        onPressed: onPressed,
        color: color,
        icon: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon),
          if (count > 0) ...[
            const SizedBox(width: 6),
            Text('$count',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: color)),
          ],
        ]),
      );
    }

    return Wrap(
      spacing: 4,
      children: [
        action(
            isLiked ? Icons.favorite : Icons.favorite_border,
            (isLiked ? 'insights_unlike' : 'insights_like').tr(),
            likes,
            isBusy ? null : onLike,
            selected: isLiked),
        if (showCommentButton)
          action(Icons.mode_comment_outlined, 'comments_title'.tr(), comments,
              onComment),
        action(Icons.share_outlined, 'Share'.tr(), shares, onShare),
      ],
    );
  }
}
