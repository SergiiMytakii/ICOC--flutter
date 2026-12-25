import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/domain/model/bible_study/bible_study.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/widget/section_list_tile.dart';
import 'package:icoc/presentation/widget/section_title.dart';
import 'package:icoc/presentation/widget/custom_refresh_indicator.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';

class OneTopicScreen extends StatelessWidget {
  final String topicId;
  OneTopicScreen({super.key, required this.topicId});
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BibleStudyBloc, BibleStudyState>(
      builder: (context, state) {
        return state.when(
          initial: () => const SizedBox(),
          loading: () => Scaffold(
            body: CustomRefreshIndicator(onRefresh: _getBibleStudyList),
          ),
          success: (topics, unreadCount, newTopicIds, newLessonIds) {
            final bibleStudy = _receiveAndPrepareBibleStudy(topics);

            return bibleStudy != null
                ? Scaffold(
                    appBar: AppBar(
                      title: SectionTitle(bibleStudy.topic, compact: true),
                      centerTitle: true,
                    ),
                    body: SafeArea(
                        top: false,
                        child: ListView.builder(
                            cacheExtent: 0,
                            itemCount: bibleStudy.lessons.length,
                            itemBuilder: (context, index) {
                              final lesson = bibleStudy.lessons[index];
                              final isNew = newLessonIds.contains(lesson.id);
                              return SectionListTile(
                                title: lesson.title,
                                number: lesson.id + 1,
                                isNew: isNew,
                                onTap: () {
                                  getIt<BibleStudyBloc>().add(
                                      BibleStudyEvent.lessonOpened(lesson.id));
                                  context.go(
                                      '/$BIBLE_STUDY/$ONE_TOPIC_SCREEN/$topicId/$ONE_LESSON_SCREEN/${lesson.id}');
                                },
                              );
                            })),
                  )
                : CustomRefreshIndicator(onRefresh: _getBibleStudyList);
          },
          error: (message) => const Scaffold(body: ErrorTextOnScreen()),
          empty: () => const SizedBox.shrink(),
        );
      },
    );
  }

  Future<void> _getBibleStudyList() async {
    getIt<BibleStudyBloc>().add(const BibleStudyEvent.listRequested());
  }

  BibleStudy? _receiveAndPrepareBibleStudy(List<BibleStudy> topics) {
    final bibleStudy = topics.firstWhere(
      (item) => item.id == int.parse(topicId),
      orElse: () {
        //search in all topics
        return getIt<BibleStudyBloc>().allTopics.firstWhere(
              (item) => item.id == int.parse(topicId),
              orElse: () => BibleStudy.defaultBibleStudy,
            );
      },
    );
    final activeLanguages =
        getIt<BibleStudyUserLanguagesHandler>().getActiveLanguages();
    if (!activeLanguages.contains(bibleStudy.lang.name) &&
        bibleStudy.lang != Languages.defaultLang) {
      getIt<BibleStudyUserLanguagesHandler>()
          .addLanguage(bibleStudy.lang.name, true)
          .then((_) => _getBibleStudyList());
      return null;
    } else {
      final sortedLessons = List<Lesson>.from(bibleStudy.lessons)
        ..sort((a, b) => a.id.compareTo(b.id));
      return bibleStudy.copyWith(lessons: sortedLessons);
    }
  }
}
