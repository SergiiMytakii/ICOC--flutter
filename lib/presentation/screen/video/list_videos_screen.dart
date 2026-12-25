import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/presentation/bloc/video_bloc/video_bloc.dart';
import 'package:icoc/presentation/screen/video/widget/video_card.dart';
import 'package:icoc/presentation/widget/animation_wrapper.dart';
import 'package:icoc/presentation/widget/section_title.dart';
import 'package:icoc/presentation/widget/custom_refresh_indicator.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/presentation/widget/no_content_warning.dart';

class ListVideosScreen extends StatefulWidget {
  final String playlistId;
  final String? playlistName;

  ListVideosScreen({super.key, required this.playlistId, this.playlistName});

  @override
  State<ListVideosScreen> createState() => _ListVideosState();
}

class _ListVideosState extends State<ListVideosScreen> {
  // Catalog refreshes (including pushes) must not replace this route's videos.
  late VideoBloc _playlist;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(screenName: 'Videos Screen');
    _openPlaylist();
  }

  @override
  void didUpdateWidget(ListVideosScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playlistId != oldWidget.playlistId) {
      _playlist.close();
      _openPlaylist();
    }
  }

  void _openPlaylist() {
    final catalog = context.read<VideoBloc>();
    _playlist =
        VideoBloc(catalog.videoRepository, catalog.videoUserLanguagesHandler);
    _getVideosList();
  }

  @override
  void dispose() {
    _playlist.close();
    super.dispose();
  }

  Future<void> _getVideosList() async {
    _playlist
        .add(VideoEvent.getVideosFromPlaylist(playlistId: widget.playlistId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: SectionTitle(widget.playlistName ?? '', compact: true),
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<VideoBloc, VideoState>(
          bloc: _playlist,
          builder: (context, state) => state.maybeWhen(
            empty: () => const NoContentWarning(),
            getVideosFromPlaylistSuccess: (youtubeVideos) {
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                cacheExtent: 0,
                itemBuilder: (context, index) => AnimationWrapper(
                  child: VideoCard(
                    youtubeVideos: youtubeVideos[index],
                    playlistName: widget.playlistName,
                  ),
                ),
                itemCount: youtubeVideos.length,
              );
            },
            loading: () =>
                CustomRefreshIndicator(onRefresh: () => _getVideosList()),
            error: (message) => _buildErrorWidget(message),
            orElse: () => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  RefreshIndicator _buildErrorWidget(String message) {
    return RefreshIndicator.adaptive(
        onRefresh: () => _getVideosList(),
        child: ListView(
          children: [
            ErrorTextOnScreen(message: message),
          ],
        ));
  }
}
