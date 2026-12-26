import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/core/helpers/language_display_helper.dart';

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
    this.showNotificationHint = true,
    this.actions,
  });

  final Map<String, dynamic> languages;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final bool onlyOne;
  final bool showNotificationHint;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected =
        languages.keys.where((key) => languages[key] == true).toList();
    Widget row(String code) {
      final label = Text(LanguageDisplayHelper.translatedDisplayName(code),
          style: theme.textTheme.bodyLarge);
      if (onlyOne) {
        return RadioListTile<String>(
            key: ValueKey(code),
            value: code,
            title: label,
            contentPadding: EdgeInsets.zero);
      }
      final checked = selected.contains(code);
      return CheckboxListTile(
        key: ValueKey(code),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: label,
        value: checked,
        onChanged: checked && selected.length == 1
            ? null
            : (value) => onChanged({...languages, code: value == true}),
      );
    }

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      children: [
        Text('Filter languages'.tr(),
            textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        if (showNotificationHint && languages.isNotEmpty)
          const LanguageNotificationHint(),
        if (languages.isEmpty)
          Text('There is nothing here yet!'.tr(), textAlign: TextAlign.center)
        else if (onlyOne)
          RadioGroup<String>(
            groupValue: selected.firstOrNull,
            onChanged: (code) {
              if (code != null)
                onChanged({for (final key in languages.keys) key: code == key});
            },
            child: Column(children: languages.keys.map(row).toList()),
          )
        else
          ...languages.keys.map(row),
        if (actions != null) ...[
          const Divider(height: 24),
          actions!,
        ],
      ],
    );
  }
}

class LanguageNotificationHint extends StatelessWidget {
  const LanguageNotificationHint({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text('language_notifications'.tr(),
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    );
  }
}
