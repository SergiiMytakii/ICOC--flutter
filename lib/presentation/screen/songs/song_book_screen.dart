import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/presentation/screen/songs/widget/song_card_highlighting.dart';
import 'package:icoc/presentation/screen/songs/widget/app_bar_song_book_screen.dart';
import 'package:icoc/presentation/screen/songs/widget/slide_actions.dart';
import 'package:icoc/presentation/screen/songs/widget/song_card.dart';
import 'package:icoc/presentation/widget/custom_refresh_indicator.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/presentation/widget/content_notice.dart';

class SongBookScreen extends StatefulWidget {
  const SongBookScreen({super.key});

  @override
  State<SongBookScreen> createState() => _SongBookScreenState();
}

class _SongBookScreenState extends State<SongBookScreen> {
  final _search = TextEditingController();
  String get query => _search.text.trim();
  late ScrollController _scrollController;

  @override
  void initState() {
    FirebaseAnalytics.instance.logScreenView(screenName: 'Song Book');
    _scrollController = ScrollController();

    final bloc = getIt<SongsBloc>();
    if (bloc.searching) bloc.add(const SongsEvent.clearSearch());
    // Fire for re-entry when songs are already loaded
    bloc.state.maybeWhen(
      success: (_, __, ___) => bloc.add(const SongsEvent.screenOpened()),
      orElse: () {},
    );
    super.initState();
  }

  @override
  void dispose() {
    _search.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: RefreshIndicator.adaptive(
        edgeOffset: 130,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          controller: _scrollController,
          cacheExtent: 0,
          physics: const BouncingScrollPhysics(),
          slivers: <Widget>[
            SongBookAppbar(
              _handleQuery,
              controller: _search,
            ),
            BlocConsumer<SongsBloc, SongsState>(
              listenWhen: (prev, curr) =>
                  prev is! GetSongsSuccessState && curr is GetSongsSuccessState,
              listener: (context, state) {
                getIt<SongsBloc>().add(const SongsEvent.screenOpened());
              },
              builder: (context, state) {
                if (isShortSongSearch(query)) {
                  return SliverToBoxAdapter(
                      child: SearchHint(
                          message: 'short_search'.tr(), onReset: _reset));
                }
                return state.when(
                  initial: () {
                    _getSongs();
                    return const SliverToBoxAdapter();
                  },
                  loading: () => _buildLoading(),
                  success: (songs, unreadCount, newSongIds) =>
                      _buildSongList(songs, newSongIds: newSongIds),
                  empty: () => _buildEmptyWarning(context),
                  searchSuccess: (songVersions) =>
                      _buildSearchResult(songVersions),
                  error: (message) => SliverFillRemaining(
                    child:
                        ErrorTextOnScreen(message: message, retry: _onRefresh),
                  ),
                );
              },
            )
          ],
        ),
      ),
    );
  }

  Future<void> _onRefresh() async {
    if (_scrollController.position.userScrollDirection ==
        ScrollDirection.reverse) {
      return; // Do not refresh when scrolling up
    }
    await _getSongs();
  }

  SliverToBoxAdapter _buildLoading() {
    return SliverToBoxAdapter(
        child: CustomRefreshIndicator(
            onRefresh: () =>
                getIt<SongsBloc>().add(const SongsEvent.songsRequested())));
  }

  Widget _buildEmptyWarning(BuildContext context) => SliverFillRemaining(
        child: ContentNotice.languages(() => showSongFilter(context)),
      );

  Widget _buildSongList(
    List<SongModel> songs, {
    Set<int> newSongIds = const {},
  }) {
    if (songs.isEmpty && query.isNotEmpty) return _noSearchResults();
    final sorted = newSongIds.isEmpty
        ? songs
        : [
            ...songs.where((s) => newSongIds.contains(s.id)),
            ...songs.where((s) => !newSongIds.contains(s.id)),
          ];
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) {
          return SongCard(
            song: sorted[index],
            isNew: newSongIds.contains(sorted[index].id),
            slideActions: [
              AddToFavorites(songId: sorted[index].id),
            ],
          );
        },
        childCount: songs.length,
      ),
    );
  }

  Widget _noSearchResults() => SliverFillRemaining(
        child: ContentNotice.search(query, _reset),
      );

  void _reset() {
    _search.clear();
    _handleQuery('');
  }

  Widget _buildSearchResult(List<SongVersionLocal> songs) {
    if (songs.isEmpty) return _noSearchResults();
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) {
          return SongCardWithHighlighting(
            song: songs[index],
          );
        },
        childCount: songs.length,
      ),
    );
  }

  Future<void> _getSongs() async {
    getIt<SongsBloc>().add(const SongsEvent.songsRequested());
  }

  void _handleQuery(String value) {
    setState(() {});
    final bloc = getIt<SongsBloc>();
    if (query.isEmpty || isShortSongSearch(query)) {
      bloc.add(const SongsEvent.clearSearch());
    } else if (isNumberSearch(query)) {
      bloc.add(SongsEvent.searchByNumber(query));
    } else {
      bloc.add(SongsEvent.searchByText(query));
    }
  }
}
