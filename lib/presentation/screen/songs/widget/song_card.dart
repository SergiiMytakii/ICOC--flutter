import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/core/helpers/extract_text_from_html.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/presentation/screen/songs/widget/song_list_tile.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/widget/animation_wrapper.dart';

class SongCard extends StatelessWidget {
  final SongModel song;
  final List<Widget> slideActions;
  final bool isNew;

  const SongCard({
    super.key,
    required this.song,
    required this.slideActions,
    this.isNew = false,
  });

  @override
  Widget build(BuildContext context) {
    final primaryLang = getIt<SongsUserLanguagesHandler>().primaryLang;
    final songVersion = song.songVersions.firstWhere(
      (version) => version.lang.name == primaryLang,
      orElse: () => song.songVersions.first,
    );

    return AnimationWrapper(
      child: Slidable(
        endActionPane: ActionPane(
          motion: const ScrollMotion(),
          children: slideActions,
        ),
        child: SongListTile(
          id: song.id,
          language: songVersion.lang.name == primaryLang
              ? null
              : songVersion.lang.name,
          title: songVersion.title,
          preview: songVersion.text.startsWith('<')
              ? FormatTextHelper.extractFormattedText(songVersion.text)
              : songVersion.text,
          isNew: isNew,
          hasVideo: song.hasVideos(),
          onTap: () {
            context.read<SongsBloc>().add(SongsEvent.songOpened(song.id));
            context.go(
              '/$SONGBOOK/$ONE_SONG_SCREEN/${song.id}?lang=${songVersion.lang.name}',
            );
          },
        ),
      ),
    );
  }
}
