import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class ContentNotice extends StatelessWidget {
  const ContentNotice({
    super.key,
    this.onRefresh,
    required this.title,
    required this.onAction,
    required this.actionLabel,
    this.icon = Icons.perm_media_outlined,
    this.subtitle,
  });

  ContentNotice.languages(VoidCallback open, {super.key})
      : onRefresh = null,
        title = 'There is nothing here yet!'.tr(),
        subtitle = 'Add more languages in the filter.'.tr(),
        actionLabel = 'choose_languages'.tr(),
        onAction = open,
        icon = Icons.filter_alt_outlined;

  ContentNotice.search(String query, VoidCallback reset, {super.key})
      : onRefresh = null,
        title = 'no_matches'.tr(args: [query]),
        subtitle = null,
        actionLabel = 'reset_search'.tr(),
        onAction = reset,
        icon = Icons.search_off;

  final Future<void> Function()? onRefresh;
  final String title;
  final String? subtitle;
  final String actionLabel;
  final VoidCallback onAction;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final view = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 44, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w600)),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(subtitle!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                    onPressed: onAction,
                    child: Text(actionLabel, textAlign: TextAlign.center)),
              ],
            ),
          ),
        ),
      ],
    );
    return onRefresh == null
        ? view
        : RefreshIndicator.adaptive(onRefresh: onRefresh!, child: view);
  }
}

bool isNumberSearch(String query) => RegExp(r'^[0-9]+$').hasMatch(query);

bool isShortSongSearch(String query) =>
    query.isNotEmpty && !isNumberSearch(query) && query.characters.length < 3;

class SearchHint extends StatelessWidget {
  final VoidCallback onReset;
  final String message;
  const SearchHint({super.key, required this.message, required this.onReset});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: onReset, child: Text('reset_search'.tr())),
        ]),
      );
}
