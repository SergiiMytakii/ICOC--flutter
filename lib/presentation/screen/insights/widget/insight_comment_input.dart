import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:icoc/core/user_state/insights_interaction_local_store.dart';
import 'package:icoc/injection.dart';

class InsightCommentInput extends StatefulWidget {
  const InsightCommentInput({
    super.key,
    required this.isSubmitting,
    required this.onSubmit,
  });

  final bool isSubmitting;
  final Future<void> Function(String text) onSubmit;

  @override
  State<InsightCommentInput> createState() => _InsightCommentInputState();
}

class _InsightCommentInputState extends State<InsightCommentInput> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(color: theme.dividerColor),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: 'comments_input_hint'.tr(),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest,
                  hintStyle: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Send'.tr(),
              color: theme.colorScheme.onPrimary,
              onPressed: widget.isSubmitting
                  ? null
                  : () async {
                      final String text = _controller.text.trim();
                      if (text.isEmpty) {
                        return;
                      }
                      await widget.onSubmit(text);
                      if (mounted) {
                        _controller.clear();
                      }
                    },
              icon: widget.isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> ensureInsightDisplayName(BuildContext context) async {
  final InsightsInteractionLocalStore localStore =
      getIt<InsightsInteractionLocalStore>();
  final String? cached = localStore.getDisplayName();
  if (cached != null && cached.isNotEmpty) {
    return cached;
  }

  String name = '';
  final String? result = await showDialog<String>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: Text('Your name'.tr()),
        content: TextField(
          onChanged: (value) => name = value,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: 'Please enter your name'.tr(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child:
                Text(MaterialLocalizations.of(dialogContext).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(name);
            },
            child:
                Text(MaterialLocalizations.of(dialogContext).saveButtonLabel),
          ),
        ],
      );
    },
  );
  if (result == null || result.trim().isEmpty) {
    return null;
  }
  final String trimmedResult = result.trim();
  await localStore.saveDisplayName(trimmedResult);
  return trimmedResult;
}
