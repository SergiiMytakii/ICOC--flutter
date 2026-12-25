import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/insights/insight_comment.dart';
import 'package:icoc/domain/model/insights/post.dart';
import 'package:icoc/domain/model/insights/post_author.dart';
import 'package:icoc/domain/model/insights/post_type.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/insights/insights_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_event.dart';
import 'package:icoc/presentation/bloc/insights/insights_state.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_bloc.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_event.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_state.dart';
import 'package:icoc/presentation/screen/insights/insights_screen.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_comments_section.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_actions_row.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_feed_item.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_inline_youtube_player.dart';
import 'package:icoc/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_translations.dart';

class _Feed extends MockBloc<InsightsEvent, InsightsState>
    implements InsightsBloc {
  final events = <InsightsEvent>[];
  @override
  void add(InsightsEvent event) => events.add(event);
}

class _Comments extends MockBloc<InsightsCommentsEvent, InsightsCommentsState>
    implements InsightsCommentsBloc {}

class _Cache extends Fake implements LocalCache {
  @override
  bool getBool(String key) => false;
  @override
  Map<String, dynamic> getMap(String key) => {'ru': true};
}

Future<void> _render(WidgetTester tester, ThemeData theme, Widget home) async {
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(EasyLocalization(
    supportedLocales: const [Locale('ru')],
    startLocale: const Locale('ru'),
    path: 'assets/translations',
    assetLoader: TestTranslations(),
    child: Builder(
        builder: (context) => MaterialApp(
              theme: theme,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: home,
            )),
  ));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => getIt.reset());
  testWidgets('Mute and post details remain separate on shallow inline videos',
      (tester) async {
    int opened = 0;
    int muted = 0;
    for (final height in [160.0, 80.0, 569.0]) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 320,
                height: height,
                child: InsightPlayerOverlay(
                  byline: SizedBox(
                      height: 118,
                      child: Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                              onPressed: () => opened++,
                              icon: const Icon(Icons.more_horiz)))),
                  controls:
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    IconButton(
                        onPressed: () => muted++,
                        icon: const Icon(Icons.volume_off_rounded)),
                  ]),
                ))),
      ));
      final details = find.byIcon(Icons.more_horiz);
      final sound = find.byIcon(Icons.volume_off_rounded);
      expect(tester.getRect(details).overlaps(tester.getRect(sound)), isFalse);
      await tester.tap(sound);
      expect(muted, 1);
      expect(opened, 0);
      await tester.tap(details);
      expect(opened, 1);
      muted = opened = 0;
    }
  });

  for (final ratio in [16 / 9, 3.0, 4.0]) {
    testWidgets(
        'A large video byline reveals the full name and leaves play accessible at $ratio',
        (tester) async {
      const name =
          'Международное содружество христианских церквей Северной Европы и Центральной Азии';
      final post = Post(
          id: 'wide',
          type: PostType.video,
          language: 'ru',
          youtubeId: 'example1234',
          mediaAspectRatios: [ratio],
          author: const PostAuthor(name: name, avatarUrl: ''),
          createdAt: DateTime(2026));
      var plays = 0;
      await _render(
          tester,
          myLightTheme,
          Scaffold(
              body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
                width: 320,
                child: InsightFeedItem(
                    post: post,
                    isLiked: false,
                    isBusy: false,
                    onLike: () {},
                    onComment: () {},
                    onShare: () {},
                    onOpenDetails: () {},
                    onPlayVideo: () => plays++)),
          )));
      final play = find.byIcon(Icons.play_arrow_rounded);
      final frame = find.byType(AspectRatio);
      expect(tester.getSize(frame), Size(320, 320 / ratio));
      final playRect = tester.getRect(play);
      expect(playRect.height, greaterThan(16));
      expect(tester.getRect(frame).contains(playRect.center), isTrue);
      for (final label in [name, 'RU']) {
        expect(tester.getRect(find.text(label)).overlaps(playRect), isFalse);
      }
      await tester.tap(play);
      expect(plays, 1);
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(find.text(name, findRichText: true), findsNWidgets(2));
      expect(plays, 1);
    });
  }

  for (final theme in [myLightTheme, myDarkTheme]) {
    testWidgets(
        'Retry loads liked posts and keeps text authors above the post in ${theme.brightness}',
        (tester) async {
      final cache = _Cache();
      getIt.registerSingleton<LocalCache>(cache);
      getIt.registerSingleton<InsightsUserLanguagesHandler>(
          InsightsUserLanguagesHandler(cache));
      final feed = _Feed();
      final states = StreamController<InsightsState>();
      addTearDown(states.close);
      whenListen(feed, states.stream,
          initialState: const InsightsState.error('Нет сети'));
      await _render(
          tester,
          theme,
          BlocProvider<InsightsBloc>.value(
              value: feed, child: const InsightsScreen()));
      expect(find.text('Нет сети'), findsOneWidget);
      await tester.tap(find.text('Повторить'));
      expect(
          feed.events, [const InsightsEvent.fetchAvailableLanguagesAndPosts()]);
      states.add(const InsightsState.loading());
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final post = Post(
          id: '1',
          type: PostType.text,
          language: 'ru',
          title: 'Текст',
          author: const PostAuthor(name: 'Автор', avatarUrl: ''),
          createdAt: DateTime(2026));
      states.add(InsightsState.loaded(
          availableLanguages: const ['ru'],
          selectedLanguages: const {'ru': true},
          likedPostIds: const {'1'},
          posts: [post, post.copyWith(id: '2', title: 'Другая запись')]));
      await tester.pumpAndSettle();
      expect(find.text('Другая запись'), findsOneWidget);
      await tester.tap(find.byTooltip('Только понравившиеся'));
      await tester.pumpAndSettle();
      expect(find.text('Другая запись'), findsNothing);
      expect(tester.getBottomLeft(find.text('Автор')).dy,
          lessThan(tester.getTopLeft(find.text('Текст')).dy));
    });

    testWidgets(
        'Switch from a centered Short to empty likes and back in ${theme.brightness}',
        (tester) async {
      final cache = _Cache();
      getIt.registerSingleton<LocalCache>(cache);
      getIt.registerSingleton<InsightsUserLanguagesHandler>(
          InsightsUserLanguagesHandler(cache));
      final feed = _Feed();
      whenListen(feed, const Stream<InsightsState>.empty(),
          initialState: InsightsState.loaded(availableLanguages: const [
            'ru'
          ], selectedLanguages: const {
            'ru': true
          }, posts: [
            Post(
                id: 'short',
                type: PostType.video,
                language: 'ru',
                title: 'Первый ролик',
                articleUrl: 'https://example.org/shorts/',
                author: const PostAuthor(name: 'Автор', avatarUrl: ''),
                createdAt: DateTime(2026))
          ]));
      await _render(
          tester,
          theme,
          BlocProvider<InsightsBloc>.value(
              value: feed, child: const InsightsScreen()));
      expect(find.text('Первый ролик'), findsOneWidget);
      final media = find.ancestor(
          of: find.byIcon(Icons.image_not_supported_outlined),
          matching: find.byType(AspectRatio));
      expect(tester.getSize(media), const Size(360, 640));
      final frame = tester.getRect(media);
      expect(frame.left, 0);
      expect(frame.top, tester.getBottomLeft(find.byType(AppBar)).dy);
      expect(frame.contains(tester.getCenter(find.text('Автор'))), isTrue);
      expect(frame.contains(tester.getCenter(find.byTooltip('Открыть запись'))),
          isTrue);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      await tester.tap(find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.favorite_border)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(find.text('Показать все записи'), findsOneWidget);
      await tester.tap(find.text('Показать все записи'));
      await tester.pumpAndSettle();
      expect(find.text('Первый ролик'), findsOneWidget);
    });

    testWidgets(
        'Reactions distinguish selected, busy and disabled comments in ${theme.brightness}',
        (tester) async {
      int likes = 0;
      bool busy = false;
      late StateSetter update;
      await _render(tester, theme,
          Scaffold(body: StatefulBuilder(builder: (context, setState) {
        update = setState;
        return InsightActionsRow(
            likes: 34,
            shares: 12,
            isLiked: true,
            isBusy: busy,
            onLike: () => likes++,
            onComment: () {},
            onShare: () {},
            showCommentButton: false);
      })));
      expect(find.byIcon(Icons.mode_comment_outlined), findsNothing);
      expect(find.text('34'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      final heart = find.byIcon(Icons.favorite);
      expect(
          IconTheme.of(tester.element(heart)).color, theme.colorScheme.primary);
      await tester.tap(heart);
      update(() => busy = true);
      await tester.pump();
      await tester.tap(heart);
      expect(likes, 1);
    });

    testWidgets(
        'Comments keep input above keyboard and dispatch once in ${theme.brightness}',
        (tester) async {
      final bloc = _Comments();
      whenListen(bloc, const Stream<InsightsCommentsState>.empty(),
          initialState: InsightsCommentsState.loaded(postId: 'post', comments: [
            InsightComment(
                id: '1',
                postId: 'post',
                displayName: 'Имя автора',
                text: 'Первый комментарий',
                createdAt: DateTime(2026)),
          ]));
      final sent = <String>[];
      await _render(
          tester,
          theme,
          Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showInsightComments(context,
                              bloc: bloc,
                              postId: 'post', onSubmit: (_, text) async {
                            sent.add(text);
                          }),
                      child: const Text('Открыть')))));
      await tester.tap(find.text('Открыть'));
      await tester.pumpAndSettle();
      expect(find.text('Первый комментарий'), findsOneWidget);
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  Пример  ');
      expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(480));
      await tester.tap(find.byTooltip('Отправить'));
      await tester.pumpAndSettle();
      expect(sent, ['Пример']);
    });
  }
}
