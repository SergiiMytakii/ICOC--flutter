import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:icoc/core/helpers/app_toast.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/favorite_song_status_bloc/favorite_songs_status_bloc.dart';
import 'package:icoc/presentation/bloc/favorite_songs_list_bloc/favorite_songs_bloc.dart';

class DeleteFromFavorites extends StatelessWidget {
  DeleteFromFavorites({
    super.key,
    required this.songId,
  });

  final int songId;

  @override
  Widget build(BuildContext context) {
    return SlidableAction(
        label: 'delete from favorites'.tr(),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: Icons.heart_broken_outlined,
        onPressed: (context) => _setFavorite(context, songId, false));
  }
}

class AddToFavorites extends StatelessWidget {
  AddToFavorites({
    super.key,
    required this.songId,
  });

  final int songId;

  @override
  Widget build(BuildContext context) {
    return SlidableAction(
        label: 'to favorite'.tr(),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: Icons.favorite,
        onPressed: (context) => _setFavorite(context, songId, true));
  }
}

Future<void> _setFavorite(
    BuildContext context, int songId, bool favorite) async {
  final failure =
      await getIt<FavoriteSongStatusBloc>().saveFavorite(songId, favorite);
  if (failure == null) {
    getIt<FavoriteSongsListBloc>().add(const FavoriteSongsEvent.getRequested());
  }
  if (context.mounted && (favorite || failure != null)) {
    AppToast.show(context,
        title: 'Favorites'.tr(),
        body:
            failure?.toUserFriendlyMessage() ?? 'Added to favorite list'.tr());
  }
}
