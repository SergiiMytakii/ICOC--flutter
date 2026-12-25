import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/core/helpers/extract_text_from_html.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/screen/songs/widget/song_list_tile.dart';

class SongCardWithHighlighting extends StatelessWidget {
  const SongCardWithHighlighting({super.key, required this.song});

  final SongVersionLocal song;

  @override
  Widget build(BuildContext context) {
    final preview = FormatTextHelper.extractFormattedText(song.text);
    // A snippet can start in the middle of an HTML tag.
    return SongListTile(
      id: song.id,
      language: song.lang,
      title: song.title,
      preview: preview.substring(preview.indexOf('>') + 1),
      searchResult: true,
      onTap: () => context.go(
        '/$SONGBOOK/$ONE_SONG_SCREEN/${song.id}?lang=${song.lang}',
      ),
    );
  }
}
