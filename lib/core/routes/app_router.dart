import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/domain/model/q&a/q&a_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/presentation/bloc/home_menu_cubit.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/screen/bible_study/bible_study_screen.dart';
import 'package:icoc/presentation/screen/bible_study/one_lesson_screen.dart';
import 'package:icoc/presentation/screen/bible_study/one_topic_screen.dart';
import 'package:icoc/presentation/screen/feedback/feedback_screen.dart';
import 'package:icoc/presentation/screen/home/about_app_screen.dart';
import 'package:icoc/presentation/screen/home/general_settings_screen.dart';
import 'package:icoc/presentation/screen/home/home_screen.dart';
import 'package:icoc/presentation/screen/home/notifications_screen.dart';
import 'package:icoc/presentation/screen/home/notification_settings_screen.dart';
import 'package:icoc/presentation/screen/home/share_app_screen.dart';
import 'package:icoc/presentation/screen/home/terms_of_use_screen.dart';
import 'package:icoc/presentation/screen/q&a/one_q&a_screen.dart';
import 'package:icoc/presentation/screen/q&a/q&a_screen.dart';
import 'package:icoc/presentation/screen/q&a/widget/video_player.dart';
import 'package:icoc/presentation/screen/songs/add_song_screen.dart';
import 'package:icoc/presentation/screen/songs/one_song_screen.dart';
import 'package:icoc/presentation/screen/songs/widget/bottom_navigation_bar.dart';
import 'package:icoc/presentation/screen/video/list_topics_screen.dart';
import 'package:icoc/presentation/screen/video/list_videos_screen.dart';
import 'package:icoc/presentation/screen/video/video_player_screen.dart';
import 'package:icoc/presentation/screen/insights/insights_screen.dart';
import 'package:icoc/presentation/screen/insights/one_insight_screen.dart';
import 'package:icoc/domain/model/insights/post.dart';
import 'package:icoc/presentation/screen/webview/webview_screen.dart';

final GoRouter router = GoRouter(
  routes: <GoRoute>[
    //main sections
    GoRoute(
        path: HOME,
        builder: (BuildContext context, GoRouterState state) =>
            const HomeScreen(),
        routes: [
          //main sections
          GoRoute(
              path: SONGBOOK,
              builder: (BuildContext context, GoRouterState state) =>
                  const MyBottomNavigationBar(),
              routes: [
                GoRoute(
                  path: '$ONE_SONG_SCREEN/:songId',
                  builder: (BuildContext context, GoRouterState state) {
                    final songId = state.pathParameters['songId'];
                    final lang = state.uri.queryParameters['lang'];

                    return OneSongScreen(
                      songId: songId ?? '',
                      primaryLang: lang ?? 'en',
                    );
                  },
                ),
                GoRoute(
                  path: ADD_SONG_SCREEN,
                  builder: (BuildContext context, GoRouterState state) =>
                      const AddSongScreen(),
                ),
              ]),
          GoRoute(
              path: Q_AND_ANSVERS,
              builder: (BuildContext context, GoRouterState state) =>
                  QuestionsAndAnswers(),
              routes: [
                GoRoute(
                  path: ONE_Q_AND_A_SCREEN,
                  builder: (BuildContext context, GoRouterState state) {
                    final QandAModel? article = state.extra is QandAModel
                        ? state.extra as QandAModel
                        : null;
                    return OneQandAScreen(article: article);
                  },
                ),
                GoRoute(
                  path: 'article/:id',
                  builder: (BuildContext context, GoRouterState state) {
                    final int? id =
                        int.tryParse(state.pathParameters['id'] ?? '');
                    final String? lang = state.uri.queryParameters['lang'];
                    return OneQandAScreen(articleId: id, langCode: lang);
                  },
                ),
                GoRoute(
                  path: '$Q_AND_A_VIDEO_PLAYER/:videoId',
                  builder: (BuildContext context, GoRouterState state) {
                    final videoId = state.pathParameters['videoId'];
                    return QandAVideoPlayer(videoId: videoId ?? '');
                  },
                ),
              ]),

          GoRoute(
              path: BIBLE_STUDY,
              builder: (BuildContext context, GoRouterState state) =>
                  const BibleStudyScreen(),
              routes: [
                // Alias route to open a lesson directly: /biblestudy/lessons/:topicId/:id
                GoRoute(
                  path: 'lessons/:topicId/:id',
                  builder: (BuildContext context, GoRouterState state) {
                    final id = state.pathParameters['id'];
                    final topicId = state.pathParameters['topicId'];
                    return OneLessonScreen(
                        lessonId: id ?? '', topicId: topicId ?? '');
                  },
                ),
                // Backward-compatible alias: /biblestudy/topics/:topicId
                GoRoute(
                    path: 'topics/:topicId',
                    builder: (BuildContext context, GoRouterState state) {
                      final id = state.pathParameters['topicId'];
                      return OneTopicScreen(topicId: id ?? '');
                    },
                    routes: [
                      // Backward-compatible alias: /biblestudy/topics/:topicId/lessons/:id
                      GoRoute(
                        path: 'lessons/:id',
                        builder: (BuildContext context, GoRouterState state) {
                          final id = state.pathParameters['id'];
                          final topicId = state.pathParameters['topicId'];
                          return OneLessonScreen(
                              lessonId: id ?? '', topicId: topicId ?? '');
                        },
                      ),
                    ]),
                GoRoute(
                    path: '$ONE_TOPIC_SCREEN/:topicId',
                    builder: (BuildContext context, GoRouterState state) {
                      final id = state.pathParameters['topicId'];
                      return OneTopicScreen(topicId: id ?? '');
                    },
                    routes: [
                      GoRoute(
                        path: '$ONE_LESSON_SCREEN/:id',
                        builder: (BuildContext context, GoRouterState state) {
                          final id = state.pathParameters['id'];
                          final topicId = state.pathParameters['topicId'];
                          return OneLessonScreen(
                              lessonId: id ?? '', topicId: topicId ?? '');
                        },
                      ),
                    ]),
              ]),
          GoRoute(
              path: VIDEO,
              builder: (BuildContext context, GoRouterState state) =>
                  ListTopicsScreen(),
              routes: [
                GoRoute(
                    path: '$LIST_VIDEOS_SCREEN/:playlistId',
                    builder: (BuildContext context, GoRouterState state) {
                      final playlistId = state.pathParameters['playlistId'];
                      final playlistName = state.extra as String?;
                      return ListVideosScreen(
                        playlistId: playlistId ?? '',
                        playlistName: playlistName,
                      );
                    },
                    routes: [
                      GoRoute(
                        path: '$VIDEO_PLAYER/:videoId',
                        builder: (BuildContext context, GoRouterState state) {
                          final videoId = state.pathParameters['videoId'];
                          return VideoPlayer(videoId: videoId ?? '');
                        },
                      ),
                    ]),
              ]),

          GoRoute(
            path: FEEDBACK_SCREEN,
            builder: (BuildContext context, GoRouterState state) =>
                const FeedbackScreen(),
          ),

          GoRoute(
            path: COMICS,
            builder: (BuildContext context, GoRouterState state) {
              final language = Localizations.localeOf(context).languageCode;
              final menu = context.read<HomeMenuCubit>().state;
              return WebViewScreen(
                url: menu.comicsUrl(language),
                initialLanguage: menu.comicsLanguageFor(language),
                titleKey: 'Comics',
              );
            },
          ),

          GoRoute(
            path: CHURCH_CONTACTS,
            builder: (BuildContext context, GoRouterState state) =>
                WebViewScreen(
              url: context.read<HomeMenuCubit>().state.contactsUrl,
              initialLanguage: Localizations.localeOf(context).languageCode,
              titleKey: 'Church contacts',
            ),
          ),

          GoRoute(
            path: WEBVIEW_SCREEN,
            builder: (BuildContext context, GoRouterState state) {
              final String? url = state.extra is String
                  ? state.extra as String
                  : state.uri.queryParameters['url'];
              return WebViewScreen(url: url ?? '');
            },
          ),

          GoRoute(
            path: INSIGHTS,
            builder: (BuildContext context, GoRouterState state) =>
                const InsightsScreen(),
            routes: [
              GoRoute(
                path: ONE_INSIGHT_SCREEN,
                builder: (BuildContext context, GoRouterState state) {
                  final Post? post =
                      state.extra is Post ? state.extra as Post : null;
                  return OneInsightScreen(post: post);
                },
              ),
              GoRoute(
                path: 'post/:id',
                builder: (BuildContext context, GoRouterState state) {
                  final id = state.pathParameters['id'];
                  final lang = state.uri.queryParameters['lang'];
                  return OneInsightScreen(postId: id ?? '', lang: lang);
                },
              ),
              GoRoute(
                path: 'article/:id',
                builder: (BuildContext context, GoRouterState state) {
                  final id = state.pathParameters['id'];
                  final lang = state.uri.queryParameters['lang'];
                  return OneInsightScreen(postId: id ?? '', lang: lang);
                },
              ),
            ],
          ),

          //menu screens

          GoRoute(
            path: SETTINGS,
            builder: (BuildContext context, GoRouterState state) =>
                const GeneralSettingsScreen(),
          ),
          GoRoute(
            path: NOTIFICATION_SETTINGS,
            builder: (BuildContext context, GoRouterState state) =>
                const NotificationSettingsScreen(),
          ),
          GoRoute(
            path: SHARE_APP_SCREEN,
            builder: (BuildContext context, GoRouterState state) =>
                const ShareAppScreen(),
          ),
          GoRoute(
            path: TERMS_OF_USE,
            builder: (BuildContext context, GoRouterState state) =>
                const TermsOfUseAndPolicy(),
          ),
          GoRoute(
            path: ABOUT_APP_SCREEN,
            builder: (BuildContext context, GoRouterState state) =>
                const AboutAppScreen(),
          ),

          GoRoute(
            path: NOTIFICATIONS_SCREEN,
            builder: (BuildContext context, GoRouterState state) =>
                NotificationsScreen(),
          ),
        ]),
  ],
);
