import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/domain/model/insights/insight_comment.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_bloc.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_event.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_state.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_comment_input.dart';

Future<void> showInsightComments(
  BuildContext context, {
  required InsightsCommentsBloc bloc,
  required String postId,
  required Future<void> Function(BuildContext, String) onSubmit,
  void Function(BuildContext, InsightsCommentsState)? listener,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      final sheet = Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: keyboard > 0 ? .95 : .6,
          minChildSize: .5,
          maxChildSize: .95,
          builder: (context, controller) =>
              BlocBuilder<InsightsCommentsBloc, InsightsCommentsState>(
            bloc: bloc,
            builder: (context, state) => Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: InsightCommentsSection(
                    state: state,
                    controller: controller,
                    onRetry: () =>
                        bloc.add(InsightsCommentsEvent.refresh(postId)),
                  ),
                ),
                InsightCommentInput(
                  isSubmitting: state.maybeMap(
                      loaded: (value) => value.isSubmitting,
                      orElse: () => false),
                  onSubmit: (text) => onSubmit(context, text),
                ),
              ],
            ),
          ),
        ),
      );
      // The detail screen already listens for submissions in its inline section.
      if (listener == null) return sheet;
      return BlocListener<InsightsCommentsBloc, InsightsCommentsState>(
        bloc: bloc,
        listener: listener,
        child: sheet,
      );
    },
  );
}

class InsightCommentsSection extends StatelessWidget {
  const InsightCommentsSection({
    super.key,
    required this.state,
    required this.onRetry,
    this.controller,
  });

  final InsightsCommentsState state;
  final VoidCallback onRetry;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final comments = state.maybeMap(
      loaded: (value) => value.comments,
      orElse: () => const <InsightComment>[],
    );
    Widget item(int index) {
      if (comments.isNotEmpty) return _Comment(comment: comments[index]);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: state.maybeMap(
          loaded: (_) => Text('comments_empty'.tr(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          error: (error) => Column(children: [
            Text(error.message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text('comments_retry'.tr())),
          ]),
          orElse: () =>
              const Center(child: CircularProgressIndicator.adaptive()),
        ),
      );
    }

    final count = comments.isEmpty ? 1 : comments.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(children: [
            Expanded(
                child: Text('comments_title'.tr(),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600))),
            IconButton(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'comments_refresh'.tr()),
          ]),
        ),
        if (controller != null)
          Expanded(
            child: ListView.builder(
              controller: controller,
              padding: EdgeInsets.zero,
              itemCount: count,
              itemBuilder: (_, index) => item(index),
            ),
          )
        else
          for (var i = 0; i < count; i++) item(i),
      ],
    );
  }
}

class _Comment extends StatelessWidget {
  const _Comment({required this.comment});
  final InsightComment comment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = comment.createdAt.toLocal();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(comment.displayName,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text(DateFormat('yyyy-MM-dd').format(date),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ]),
          const SizedBox(height: 4),
          Text(comment.text, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
