import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/presentation/widget/section_title.dart';
import 'package:icoc/domain/model/feedback/feedback_model.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/feedback_bloc/feedback_bloc.dart';
import 'package:icoc/presentation/screen/feedback/widget/feedback_form.dart';
import 'package:icoc/presentation/widget/animation_wrapper.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/presentation/widget/loading.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  @override
  void initState() {
    FirebaseAnalytics.instance.logScreenView(screenName: 'Feedback');

    getIt<FeedbackBloc>().add(const FeedbackEvent.listRequested());
    super.initState();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(title: SectionTitle('Feedbacks'.tr()), centerTitle: true),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                  child: BlocBuilder<FeedbackBloc, FeedbackState>(
                builder: (context, state) => state.when(
                  initial: () => const SizedBox.shrink(),
                  loading: () => const Loading(),
                  getFeedbackListSuccess: (feedbacks) => feedbacks.isEmpty
                      ? Center(child: Text('There is nothing here yet!'.tr()))
                      : ListView.separated(
                          cacheExtent: 0,
                          itemCount: feedbacks.length,
                          itemBuilder: (_, index) => AnimationWrapper(
                              child: FeedbackEntry(feedback: feedbacks[index])),
                          separatorBuilder: (_, __) => const Divider(
                              height: 1, indent: 16, endIndent: 16),
                        ),
                  error: (message) => SingleChildScrollView(
                      child: ErrorTextOnScreen(message: message)),
                ),
              )),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => showModalBottomSheet<void>(
                      isScrollControlled: true,
                      useSafeArea: true,
                      context: context,
                      builder: (_) => const FeedbackForm(),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    label: Text('feedback_write'.tr(),
                        textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class FeedbackEntry extends StatelessWidget {
  const FeedbackEntry({super.key, required this.feedback});
  final FeedbackModel feedback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final date = DateTime.tryParse(feedback.date);
    final reply = feedback.comment?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: colors.surfaceContainerHighest,
                foregroundColor: colors.onSurfaceVariant,
                child: feedback.name.trim().isEmpty
                    ? const Icon(Icons.person_outline, size: 18)
                    : Text(feedback.name.trim().characters.first.toUpperCase(),
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: colors.onSurfaceVariant)),
              ),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(feedback.name,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600))),
              if (date != null) ...[
                const SizedBox(width: 8),
                Text(DateFormat('dd.MM.yyyy').format(date),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant)),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(feedback.text,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.4)),
          if (reply.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.reply_rounded,
                          size: 18, color: colors.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Expanded(
                          child: Text('Responce from developer:'.tr(),
                              style: theme.textTheme.labelLarge
                                  ?.copyWith(color: colors.onSurfaceVariant))),
                    ]),
                    const SizedBox(height: 4),
                    Text(reply, style: theme.textTheme.bodyMedium),
                  ]),
            ),
          ],
        ],
      ),
    );
  }
}
