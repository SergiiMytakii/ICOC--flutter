import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:icoc/core/errors/failures.dart';
import 'package:icoc/data/repository_impl/video_repository_impl.dart';
import 'package:icoc/domain/data_sources/remote/firebase_data_source.dart';
import 'package:icoc/domain/data_sources/remote/http_client.dart';

class _Firebase extends Fake implements FirebaseDataSource {}

class _Page extends Fake implements HttpClient {
  _Page(this.html);
  final String html;

  @override
  Future<http.Response> get(Uri url, {Map<String, String>? headers}) async =>
      http.Response.bytes(utf8.encode(html), 200);
}

void main() {
  test('playlist titles stay with their video in escaped mobile data',
      () async {
    final json = jsonEncode({
      'contents': [
        {
          'title': {
            'runs': [
              {'text': 'Description'}
            ]
          }
        },
        for (final id in ['abcd1234567', 'efgh1234567'])
          {
            'lockupViewModel': {
              'contentType': 'LOCKUP_CONTENT_TYPE_VIDEO',
              'contentId': id,
              'metadata': {
                'lockupMetadataViewModel': {
                  'title': {'content': 'Назва $id'}
                }
              },
              'rendererContext': {'videoId': id},
            }
          },
      ],
    });
    final escaped = json.replaceAll('"', r'\x22').replaceAll('{', r'\x7b');
    final repo = VideoRepositoryImpl(
        _Firebase(), _Page("<script>var ytInitialData = '$escaped';</script>"));
    final result = await repo.fetchVideosFromPlaylist('playlist');
    final videos = result.fold((failure) => fail('$failure'), (items) => items);
    expect(
        videos.map((v) => v.title), ['Назва abcd1234567', 'Назва efgh1234567']);
    expect(videos.map((v) => v.link), ['abcd1234567', 'efgh1234567']);
  });

  test('unstructured video IDs never inherit unrelated page headings',
      () async {
    final repo = VideoRepositoryImpl(
        _Firebase(),
        _Page(
            '<script>other = {"title":{"runs":[{"text":"Description"}]},"videoId":"abcd1234567"};</script>'));
    final result = await repo.fetchVideosFromPlaylist('legacy');
    final video =
        result.fold((failure) => fail('$failure'), (items) => items.single);
    expect(video.link, 'abcd1234567');
    expect(video.title, isNull);
  });

  test('missing playlist is distinct from a network failure', () async {
    final repo = VideoRepositoryImpl(
        _Firebase(),
        _Page(
            '''<script>var ytInitialData = {"alerts":[{"alertRenderer":{"type":"ERROR","text":{"runs":[{"text":"The playlist does not exist."}]}}}]};</script>'''));
    final result = await repo.fetchVideosFromPlaylist('missing');
    expect(result.fold((failure) => failure, (_) => null),
        const Failure.notFound());
  });

  test('desktop playlist keeps the supplied thumbnail and title', () async {
    final repo = VideoRepositoryImpl(
        _Firebase(),
        _Page(
            '''<script>var ytInitialData = {"contents":[{"playlistVideoRenderer":{"videoId":"abcd1234567","title":{"runs":[{"text":"Intro"}]},"thumbnail":{"thumbnails":[{"url":"image"}]}}}]};</script>'''));
    final result = await repo.fetchVideosFromPlaylist('desktop');
    final video =
        result.fold((failure) => fail('$failure'), (items) => items.single);
    expect(video.title, 'Intro');
    expect(video.thumbnail, 'image');
  });
}
