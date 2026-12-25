import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_html/flutter_html.dart' as html;
import 'package:icoc/core/constants.dart';
import 'package:icoc/domain/model/bible_study/bible_study.dart';
import 'package:icoc/core/helpers/bible_reference_link_handler.dart';
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';
import 'package:icoc/presentation/bloc/font_size_bloc/font_size_bloc.dart';
import 'package:icoc/core/helpers/extract_text_from_html.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/presentation/widget/font_size_adjust_bottom_sheet.dart';
import 'package:icoc/presentation/widget/scale_text.dart';
import 'package:icoc/presentation/widget/reading_styles.dart';
import 'package:icoc/presentation/widget/section_title.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:icoc/presentation/widget/keep_screen_awake.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';

class OneLessonScreen extends StatefulWidget {
  final String lessonId;
  final String topicId;

  const OneLessonScreen(
      {super.key, required this.lessonId, required this.topicId});

  @override
  State<OneLessonScreen> createState() => _OneLessonScreenState();
}

class _OneLessonScreenState extends State<OneLessonScreen>
    with WidgetsBindingObserver, KeepScreenAwake {
  late final ScrollController _scrollController;
  double _lastOffset = 0;
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight
    ]);
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      _lastOffset = _scrollController.offset;
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _saveReadingPosition();
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveReadingPosition();
    }
  }

  @override
  Widget build(BuildContext context) {
    final fontSizeAdjust = FontSizeAdjustBottomSheet(context: context);

    return BlocBuilder<BibleStudyBloc, BibleStudyState>(
      builder: (context, state) {
        return state.when(
            initial: () => const Scaffold(body: SizedBox()),
            loading: () => const Scaffold(
                body: Center(child: CircularProgressIndicator())),
            success: (topics, unreadCount, newTopicIds, newLessonIds) {
              final topic =
                  context.read<BibleStudyBloc>().topicById(widget.topicId);
              final lessonId = int.tryParse(widget.lessonId);
              final lesson =
                  topic?.lessons.where((l) => l.id == lessonId).firstOrNull;
              if (topic == null || lesson == null) {
                return const Scaffold(body: ErrorTextOnScreen());
              }
              final lessonHtml = BibleReferenceLinkHandler.preprocessHtml(
                lesson.text,
                langHint: topic.lang.name,
              );
              _tryRestore();
              return Scaffold(
                appBar: AppBar(
                  title: SectionTitle(lesson.title, compact: true),
                  centerTitle: true,
                  actions: [
                    IconButton(
                      tooltip: 'Share'.tr(),
                      icon: const Icon(Icons.share),
                      onPressed: () => _share(lesson),
                    ),
                    IconButton(
                      tooltip: 'Font size'.tr(),
                      icon: const Icon(Icons.text_fields_outlined),
                      onPressed: () => fontSizeAdjust.bottomSheet(),
                    ),
                  ],
                ),
                body: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      child: SelectionArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
                          child: BlocBuilder<FontSizeBloc, FontSizeState>(
                            builder: (context, fontState) {
                              return fontState.maybeWhen(
                                success: (fontSize) => ScaleText(
                                  fontSize: fontSize ?? 14,
                                  child: html.Html(
                                    data: lessonHtml,
                                    onLinkTap: (url, __, ___) async {
                                      if (url == null || url.isEmpty) return;
                                      final handled =
                                          await BibleReferenceLinkHandler
                                              .handleLinkTap(context,
                                                  url: url,
                                                  langHint: topic.lang.name);
                                      if (!handled && context.mounted)
                                        await launchUrl(Uri.parse(url));
                                    },
                                    style:
                                        readingStyles(context, fontSize ?? 14),
                                  ),
                                ),
                                orElse: () => const SizedBox(),
                              );
                            },
                          ),
                        ),
                      ),
                    )),
              );
            },
            error: (message) => Scaffold(
                body: ErrorTextOnScreen(
                    message: message,
                    retry: () => context
                        .read<BibleStudyBloc>()
                        .add(const BibleStudyEvent.listRequested()))),
            empty: () => const Scaffold(body: ErrorTextOnScreen()));
      },
    );
  }

  void _share(Lesson lesson) {
    final link =
        '$ICOC_WEB_PAGE/$BIBLE_STUDY/$ONE_TOPIC_SCREEN/${widget.topicId}/$ONE_LESSON_SCREEN/${lesson.id}';
    final hint = 'Open in ICOC app:'.tr();

    final text =
        '${lesson.title}\n\n${FormatTextHelper.extractFormattedText(lesson.text)}\n\n$hint\n$link';

    SharePlus.instance.share(ShareParams(text: text));
  }

  void _saveReadingPosition() {
    final position = _lastOffset;
    getIt<LocalCache>().saveMap(StorageKeys.bibleStudyReadPosition, {
      'topicId': widget.topicId,
      'lessonId': widget.lessonId,
      'offset': position,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void _tryRestore() {
    if (_restored) return;
    final map = getIt<LocalCache>().getMap(StorageKeys.bibleStudyReadPosition);
    final topicId = map?['topicId']?.toString();
    final lessonId = map?['lessonId']?.toString();
    final offset =
        (map?['offset'] is num) ? (map?['offset'] as num).toDouble() : 0.0;
    if (topicId == widget.topicId && lessonId == widget.lessonId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(offset);
          _restored = true;
        }
      });
    }
  }
}
