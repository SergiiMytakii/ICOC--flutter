import 'package:flutter/material.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.compact = false});

  final String title;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: (compact ? text.titleMedium : text.titleLarge)!.copyWith(
        height: 1.15,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
