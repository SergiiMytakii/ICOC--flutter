import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:icoc/presentation/bloc/home_menu_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/core/helpers/app_badge_sync.dart';
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';
import 'package:icoc/presentation/bloc/favorite_song_status_bloc/favorite_songs_status_bloc.dart';
import 'package:icoc/presentation/bloc/favorite_songs_list_bloc/favorite_songs_bloc.dart';
import 'package:icoc/presentation/bloc/feedback_bloc/feedback_bloc.dart';
import 'package:icoc/presentation/bloc/font_size_bloc/font_size_bloc.dart';
import 'package:icoc/presentation/bloc/notifications_bloc/notifications_bloc.dart';
import 'package:icoc/presentation/bloc/q&a_bloc/list_q&a/q&a_bloc.dart';
import 'package:icoc/presentation/bloc/q&a_bloc/one_q&a/one_q&a_bloc.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/presentation/bloc/video_bloc/video_bloc.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/insights/insights_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_event.dart';

class MyMultiblocProvider extends StatelessWidget {
  final Widget child;

  const MyMultiblocProvider({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<HomeMenuCubit>(
          create: (_) => HomeMenuCubit(FirebaseFirestore.instance
              .doc('AppSettings/homeMenu')
              .snapshots()
              .map((snapshot) => snapshot.data())),
        ),
        BlocProvider<SongsBloc>(
          create: (BuildContext context) =>
              getIt<SongsBloc>()..add(const SongsEvent.songsRequested()),
          lazy: false,
        ),
        BlocProvider<FontSizeBloc>(
          create: (BuildContext context) =>
              getIt<FontSizeBloc>()..add(const FontSizeRequested()),
        ),
        BlocProvider<FavoriteSongsListBloc>(
          create: (BuildContext context) => getIt<FavoriteSongsListBloc>(),
        ),
        BlocProvider<FavoriteSongStatusBloc>(
          create: (BuildContext context) => getIt<FavoriteSongStatusBloc>(),
        ),
        BlocProvider<BibleStudyBloc>(
          create: (BuildContext context) => getIt<BibleStudyBloc>()
            ..add(const BibleStudyEvent.listRequested()),
          lazy: false,
        ),
        BlocProvider<QandABloc>(
          create: (BuildContext context) =>
              getIt<QandABloc>()..add(const QandAEvent.getLangs()),
          lazy: false,
        ),
        BlocProvider<OneQandABloc>(
            create: (BuildContext context) => getIt<OneQandABloc>()),
        BlocProvider<NotificationsBloc>(
          create: (BuildContext context) => getIt<NotificationsBloc>(),
        ),
        BlocProvider<VideoBloc>(
          create: (BuildContext context) => getIt<VideoBloc>(),
        ),
        BlocProvider<FeedbackBloc>(
          create: (BuildContext context) => getIt<FeedbackBloc>(),
        ),
        BlocProvider<InsightsBloc>(
          create: (BuildContext context) => getIt<InsightsBloc>()
            ..add(const InsightsEvent.fetchAvailableLanguagesAndPosts()),
          lazy: false,
        ),
      ],
      child: AppBadgeSync(child: child),
    );
  }
}
