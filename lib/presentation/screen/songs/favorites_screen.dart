import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/favorite_songs_list_bloc/favorite_songs_bloc.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/presentation/widget/loading.dart';

import 'package:icoc/presentation/screen/songs/widget/slide_actions.dart';
import 'package:icoc/presentation/screen/songs/widget/song_card.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    _getFavoriteSongs();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('bottom_navigation_bar_favorites'.tr()),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: RefreshIndicator.adaptive(
        onRefresh: () => _getFavoriteSongs(),
        child: BlocBuilder<FavoriteSongsListBloc, FavoriteSongsState>(
          builder: (context, state) {
            return state.when(
              initial: () => Container(),
              loading: () => const Center(child: Loading()),
              success: (songs) => songs.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 96),
                      children: [
                        Icon(Icons.favorite_border,
                            size: 40,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text('favorite_hint'.tr(),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium),
                      ],
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: songs.length,
                      itemBuilder: (BuildContext context, int index) {
                        return SongCard(
                          song: songs[index],
                          slideActions: [
                            DeleteFromFavorites(songId: songs[index].id),
                          ],
                        );
                      },
                    ),
              error: (errorMessage) => ErrorTextOnScreen(
                  message: errorMessage, retry: _getFavoriteSongs),
            );
          },
        ),
      ),
    );
  }

  Future<void> _getFavoriteSongs() async {
    getIt<FavoriteSongsListBloc>().add(const FavoriteSongsEvent.getRequested());
  }
}
