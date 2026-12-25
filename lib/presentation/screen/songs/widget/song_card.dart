import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/core/helpers/extract_text_from_html.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/main.dart';
import 'package:icoc/presentation/screen/songs/widget/song_list_tile.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/widget/animation_wrapper.dart';

import 'package:icoc/core/constants.dart';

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

  SongVersion get primarySongVersion {
    final primaryLang =
        getIt<LocalCache>().getString(StorageKeys.primaryLang) ?? locale;
    return song.songVersions.firstWhere(
      (version) => version.lang.name == primaryLang,
      orElse: () => song.songVersions.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final songVersion = primarySongVersion;

    return AnimationWrapper(
      child: Slidable(
        endActionPane: ActionPane(
          motion: const ScrollMotion(),
          children: slideActions,
        ),
        child: SongListTile(
          id: song.id,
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
