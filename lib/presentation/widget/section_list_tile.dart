import 'package:flutter/material.dart';
import 'package:icoc/presentation/widget/animation_wrapper.dart';

class SectionListTile extends StatelessWidget {
  const SectionListTile({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.number,
    this.icon,
    this.isNew = false,
  }) : assert((number == null) != (icon == null));

  final String title;
  final String? subtitle;
  final int? number;
  final IconData? icon;
  final bool isNew;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final description = subtitle?.trim() ?? '';
    final leadingWidth = number == null
        ? 40.0
        : MediaQuery.textScalerOf(context).scale(14) * 2.8;
    return AnimationWrapper(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  SizedBox(
                    width: leadingWidth,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        if (number != null)
                          Text('$number',
                              style: theme.textTheme.titleSmall!.copyWith(
                                color: colors.onSurfaceVariant,
                              ))
                        else
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(icon,
                                size: 22, color: colors.onSurfaceVariant),
                          ),
                        if (isNew)
                          PositionedDirectional(
                            end: -2,
                            top: -4,
                            child: Icon(Icons.circle,
                                size: 9, color: colors.error),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title.trim(),
                            style: theme.textTheme.titleMedium!.copyWith(
                              height: 1.32,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            )),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(description,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium!.copyWith(
                                height: 1.4,
                                color: colors.onSurfaceVariant,
                              )),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right,
                      size: 22, color: colors.onSurfaceVariant),
                ],
              ),
            ),
            Divider(
                height: 1,
                thickness: 0.6,
                indent: leadingWidth + 28,
                endIndent: 16),
          ],
        ),
      ),
    );
  }
}
