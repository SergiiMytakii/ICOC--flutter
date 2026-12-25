import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:icoc/domain/data_sources/remote/http_client.dart';
import 'package:injectable/injectable.dart';

import 'package:icoc/core/constants.dart';
import 'package:icoc/domain/data_sources/remote/firebase_data_source.dart';
import 'package:icoc/core/helpers/error_logger.dart';
import 'package:icoc/domain/model/youtube_video/youtube_video.dart';
import 'package:icoc/domain/model/playlist/playlist.dart';
import 'package:icoc/domain/repository/video_repository.dart';
import 'package:icoc/core/errors/failures.dart';

@dev
@prod
@Injectable(as: VideoRepository)
class VideoRepositoryImpl extends VideoRepository {
  final FirebaseDataSource firebaseDataSource;
  final HttpClient httpClient;
  VideoRepositoryImpl(this.firebaseDataSource, this.httpClient);

  @override
  Future<Either<Failure, List<Playlist>>> getVideoList() async {
    try {
      final QuerySnapshot snapshot = await firebaseDataSource
          .getFromFirebase(FirebaseCollections.Video.name);
      final List<Playlist> playlists = _listFromSnapshot(snapshot);
      return Right(playlists);
    } catch (e, stackTrace) {
      logError(e, stackTrace);
      return const Left(Failure.serverError());
    }
  }

  @override
  Future<Either<Failure, List<YoutubeVideo>>> fetchVideosFromPlaylist(
      String playlistId) async {
    try {
      final url =
          Uri.parse('https://www.youtube.com/playlist?list=$playlistId');
      final response = await httpClient.get(url);

      if (response.statusCode == 200) {
        final html = utf8.decode(response.bodyBytes, allowMalformed: true);
        final data = _initialData(html);
        final alerts = data?['alerts'];
        if (alerts is List &&
            alerts.any((a) => a['alertRenderer']?['type'] == 'ERROR')) {
          return const Left(Failure.notFound());
        }
        final videos =
            _parsePlaylistPage(html, playlistId, data?['contents'] ?? data);
        if (videos.isNotEmpty) {
          return Right(videos);
        }
      }
      logError(
          'YouTube playlist scraping failed: ${response.statusCode}', null);
      return const Left(Failure.networkError());
    } catch (e, stackTrace) {
      logError(e, stackTrace);
      return const Left(Failure.networkError());
    }
  }

  Map<String, dynamic>? _initialData(String html) {
    // Mobile pages wrap JSON in an escaped JavaScript string.
    final mobile = RegExp(r"var ytInitialData\s*=\s*'(.+?)';", dotAll: true)
        .firstMatch(html);
    final raw = mobile == null
        ? RegExp(r'var ytInitialData\s*=\s*(\{.+?\});\s*</script>',
                dotAll: true)
            .firstMatch(html)
            ?.group(1)
        : mobile
            .group(1)!
            .replaceAllMapped(RegExp(r"\\(x[0-9a-fA-F]{2}|[\\'/])"), (m) {
            final escape = m[1]!;
            return escape.length == 1
                ? escape
                : String.fromCharCode(
                    int.parse(escape.substring(1), radix: 16));
          });
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      return data is Map<String, dynamic> ? data : null;
    } on FormatException {
      return null;
    }
  }

  List<YoutubeVideo> _parsePlaylistPage(
      String html, String playlistId, dynamic data) {
    final videos = <YoutubeVideo>[];
    final seen = <String>{};
    _extractVideosFromJson(data, playlistId, videos, seen);
    if (videos.isNotEmpty) return videos;

    // Unstructured pages can contain unrelated headings. Keep only the IDs.
    final videoIdRegex = RegExp(r'"videoId"\s*:\s*"([a-zA-Z0-9_-]{11})"');
    for (final match in videoIdRegex.allMatches(html)) {
      final videoId = match.group(1)!;
      if (!seen.add(videoId)) continue;
      videos.add(YoutubeVideo(
        lang: Languages.defaultLang,
        title: null,
        link: videoId,
        thumbnail: 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
        playlistId: playlistId,
      ));
    }

    return videos;
  }

  void _extractVideosFromJson(
    dynamic node,
    String playlistId,
    List<YoutubeVideo> videos,
    Set<String> seen,
  ) {
    if (node is Map) {
      final lockup = node['lockupViewModel'];
      if (lockup is Map &&
          lockup['contentType'] == 'LOCKUP_CONTENT_TYPE_VIDEO') {
        final id = lockup['contentId'];
        if (id is String && id.isNotEmpty && seen.add(id)) {
          final metadata = lockup['metadata']?['lockupMetadataViewModel'];
          videos.add(YoutubeVideo(
            lang: Languages.defaultLang,
            title: metadata?['title']?['content'] as String?,
            link: id,
            thumbnail: 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
            playlistId: playlistId,
          ));
        }
        return;
      }
      // A playlistVideoRenderer contains videoId + title
      if (node.containsKey('playlistVideoRenderer')) {
        final renderer = node['playlistVideoRenderer'] as Map<String, dynamic>;
        final videoId = renderer['videoId'] as String?;
        if (videoId != null && !seen.contains(videoId)) {
          seen.add(videoId);
          final title = (renderer['title']?['runs'] as List?)
              ?.firstOrNull?['text'] as String?;
          final thumbnail = ((renderer['thumbnail']?['thumbnails'] as List?)
              ?.lastOrNull)?['url'] as String?;
          videos.add(YoutubeVideo(
            lang: Languages.defaultLang,
            title: title,
            link: videoId,
            thumbnail:
                thumbnail ?? 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
            playlistId: playlistId,
          ));
        }
        return;
      }
      for (final value in node.values) {
        _extractVideosFromJson(value, playlistId, videos, seen);
      }
    } else if (node is List) {
      for (final item in node) {
        _extractVideosFromJson(item, playlistId, videos, seen);
      }
    }
  }
}

List<Playlist> _listFromSnapshot(QuerySnapshot snapshot) {
  final List<Playlist> playlists = snapshot.docs.map((doc) {
    return Playlist.fromJson(doc.data() as Map<String, dynamic>);
  }).toList();
  return playlists;
}
