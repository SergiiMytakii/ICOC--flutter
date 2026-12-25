import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/presentation/widget/checkbox_list_tile.dart';

Future<void> showLanguageFilter(BuildContext context, Widget filter) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .65),
        child: filter,
      ),
    ),
  );
}

class LanguageFilterSheet extends StatelessWidget {
  const LanguageFilterSheet({
    super.key,
    required this.languages,
    required this.onChanged,
    this.onlyOne = false,
    this.actions,
  });

  final Map<String, dynamic> languages;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final bool onlyOne;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      children: [
        Text('Filter languages'.tr(),
            textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        if (languages.isEmpty)
          Text('There is nothing here yet!'.tr(), textAlign: TextAlign.center)
        else
          for (final language in languages.keys)
            MyCheckboxListTile(
              key: ValueKey(language),
              allLanguages: languages,
              label: language,
              callback: onChanged,
              onlyOneActiveLangAllowed: onlyOne,
            ),
        if (actions != null) ...[
          const Divider(height: 24),
          actions!,
        ],
      ],
    );
  }
}
