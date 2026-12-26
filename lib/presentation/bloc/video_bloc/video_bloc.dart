import 'package:bloc/bloc.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/domain/model/youtube_video/youtube_video.dart';
import 'package:icoc/domain/model/playlist/playlist.dart';
import 'package:icoc/domain/repository/video_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:dartz/dartz.dart';
import 'package:icoc/core/errors/failures.dart';

part 'video_event.dart';
part 'video_state.dart';
part 'video_bloc.freezed.dart';

@singleton
class VideoBloc extends Bloc<VideoEvent, VideoState> {
  final VideoRepository videoRepository;
  final VideosUserLanguagesHandler videoUserLanguagesHandler;
  List<Playlist> playlists = [];
  VideoBloc(this.videoRepository, this.videoUserLanguagesHandler)
      : super(const VideoState.initial()) {
    on<VideoEvent>((event, emit) async {
      await event.map(
        listRequested: (event) => _onVideoListRequested(event, emit),
        getVideosFromPlaylist: (event) => _onGetVideosFromPlaylist(event, emit),
      );
    });
  }

  Future<void> _onVideoListRequested(
    VideoListRequested event,
    Emitter<VideoState> emit,
  ) async {
    emit(const VideoState.loading());
    final Either<Failure, List<Playlist>> result =
        await videoRepository.getVideoList();
    return result.fold(
      (failure) => emit(VideoState.error(failure.toUserFriendlyMessage())),
      (allPlaylists) async {
        playlists = await videoUserLanguagesHandler.filterCatalog(
            allPlaylists, (playlist) => playlist.lang.name);
        if (playlists.isNotEmpty) {
          emit(VideoState.getVideoListSuccess(playlists));
        } else {
          emit(const VideoState.empty());
        }
      },
    );
  }

  Future<void> _onGetVideosFromPlaylist(
    GetVideosFromPlaylist event,
    Emitter<VideoState> emit,
  ) async {
    emit(const VideoState.loading());
    final Either<Failure, List<YoutubeVideo>> result =
        await videoRepository.fetchVideosFromPlaylist(event.playlistId);
    return result.fold(
      (failure) => emit(failure is NotFound
          ? const VideoState.empty()
          : VideoState.error(failure.toUserFriendlyMessage())),
      (youtubeVideos) {
        if (youtubeVideos.isNotEmpty) {
          emit(VideoState.getVideosFromPlaylistSuccess(youtubeVideos));
        } else {
          emit(const VideoState.empty());
        }
      },
    );
  }
}
