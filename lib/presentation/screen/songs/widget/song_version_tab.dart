import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_html/flutter_html.dart' as html;
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/helpers/youtube_thumbnail_helper.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:icoc/domain/model/youtube_video/youtube_video.dart';
import 'package:icoc/presentation/screen/songs/widget/video_card.dart';
import 'package:icoc/presentation/widget/scale_text.dart';
import 'package:icoc/presentation/widget/youtube/youtube_embedded_player.dart';
import 'package:icoc/presentation/widget/youtube_video_player_screen.dart';
import 'package:logger/logger.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';

import 'package:icoc/presentation/bloc/font_size_bloc/font_size_bloc.dart';

class SongVersionTab extends StatefulWidget {
  SongVersionTab({super.key, required this.songVersion});

  final SongVersion songVersion;

  @override
  State<SongVersionTab> createState() => _SongVersionTabState();
}

class _SongVersionTabState extends State<SongVersionTab>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  static const double _playerAspectRatio = 16 / 9;
  static const double _miniPlayerHeaderHeight = 48;
  static const double _minimumScrollableContentHeight = 72;

  final log = Logger();

  late AnimationController _controller;
  late Animation<double> _animation;
  bool showVideos = false;
  bool miniPlayerOpened = true;
  bool videoIsPlaying = false;
  String? _currentVideoId;
  final ScrollController _scrollController = ScrollController();
  bool _autoScroll = false;
  double _scrollSpeed = 40;
  Timer? _scrollTimer;
  int _transpose = 0;
  late String _transposeKey;
  late String _speedKey;
  bool _initialVideoAutoplayStarted = false;
  bool _openingFullscreenVideo = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    _controller = AnimationController(
        duration: const Duration(
            milliseconds: 500), // Set the duration of the animation
        vsync: this,
        lowerBound: 0.48);
    // Create a curved animation
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    _controller.addListener(() {
      setState(() {}); // Trigger a rebuild on each animation frame
    });
    _transposeKey =
        '${StorageKeys.songTranspose}_${widget.songVersion.id}_${widget.songVersion.lang.name}';
    _speedKey =
        '${StorageKeys.songScrollSpeed}_${widget.songVersion.id}_${widget.songVersion.lang.name}';
    final savedTranspose =
        getIt<LocalCache>().getDouble(_transposeKey) as double?;
    if (savedTranspose != null) {
      _transpose = savedTranspose.round();
    }
    final savedSpeed = getIt<LocalCache>().getDouble(_speedKey) as double?;
    if (savedSpeed != null) {
      _scrollSpeed = savedSpeed;
    }
    super.initState();
  }

  @override
  void didUpdateWidget(covariant SongVersionTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songVersion.id != widget.songVersion.id) {
      _initialVideoAutoplayStarted = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _maybeAutoplayFirstVideo();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    _scrollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return BlocBuilder<FontSizeBloc, FontSizeState>(
      builder: (context, state) {
        return state.maybeWhen(
          success: (fontSize) => ScaleText(
            fontSize: fontSize ?? 14,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return Column(
                  children: [
                    if (widget.songVersion.isChords &&
                        _hasChordsFormat(widget.songVersion.text))
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        child: Row(
                          children: [
                            IconButton(
                              color: colors.primary,
                              onPressed: () {
                                setState(() {
                                  _transpose -= 1;
                                });
                                getIt<LocalCache>().saveDouble(
                                    _transposeKey, _transpose.toDouble());
                              },
                              tooltip: 'Transpose down'.tr(),
                              icon: const Icon(Icons.music_note_outlined),
                            ),
                            Text(
                              '$_transpose',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium!
                                  .copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              color: colors.primary,
                              onPressed: () {
                                setState(() {
                                  _transpose += 1;
                                });
                                getIt<LocalCache>().saveDouble(
                                    _transposeKey, _transpose.toDouble());
                              },
                              tooltip: 'Transpose up'.tr(),
                              icon: const Icon(Icons.music_note),
                            ),
                            const SizedBox(width: 16),
                            IconButton(
                              color: colors.primary,
                              onPressed: () {
                                setState(() {
                                  _autoScroll = !_autoScroll;
                                  if (_autoScroll) {
                                    _startAutoScroll();
                                  } else {
                                    _stopAutoScroll();
                                  }
                                });
                              },
                              tooltip: _autoScroll
                                  ? 'Pause autoscroll'.tr()
                                  : 'Start autoscroll'.tr(),
                              icon: Icon(_autoScroll
                                  ? Icons.pause_circle
                                  : Icons.play_circle_outline),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Tooltip(
                                message: 'Scroll speed'.tr(),
                                child: Slider(
                                  value: _scrollSpeed,
                                  min: 20,
                                  max: 100,
                                  activeColor: colors.primary,
                                  inactiveColor: colors.outlineVariant,
                                  onChanged: (v) {
                                    setState(() {
                                      _scrollSpeed = v;
                                    });
                                    getIt<LocalCache>()
                                        .saveDouble(_speedKey, _scrollSpeed);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          child: SelectionArea(
                            child: Column(
                              children: [
                                Text(
                                  widget.songVersion.title,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium!
                                      .copyWith(
                                          fontSize: (fontSize ?? 14) + 5,
                                          fontWeight: FontWeight.bold),
                                ),
                                if (widget.songVersion.description
                                        ?.trim()
                                        .isNotEmpty ??
                                    false)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      widget.songVersion.description!,
                                      textAlign: TextAlign.center,
                                      style:
                                          theme.textTheme.bodyMedium!.copyWith(
                                        color: colors.onSurfaceVariant,
                                        fontSize: fontSize ?? 14,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 20),
                                widget.songVersion.text.startsWith('<')
                                    ? html.Html(
                                        data: (widget.songVersion.isChords &&
                                                _hasChordsFormat(
                                                    widget.songVersion.text))
                                            ? _highlightChordsHtml(
                                                _applyTranspose(
                                                  widget.songVersion.text,
                                                  _transpose,
                                                ),
                                              )
                                            : widget.songVersion.text,
                                        style: {
                                          '.song-chord': html.Style(
                                            color: colors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          'body': html.Style(
                                              color: colors.onSurface,
                                              alignment: Alignment.center,
                                              fontSize: html.FontSize(
                                                  fontSize ?? 14)),
                                        },
                                      )
                                    : (widget.songVersion.isChords &&
                                            _hasChordsFormat(
                                                widget.songVersion.text))
                                        ? RichText(
                                            textScaler: MediaQuery.textScalerOf(
                                                context),
                                            textAlign: TextAlign.center,
                                            text: TextSpan(
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium!
                                                  .copyWith(
                                                      fontSize: fontSize ?? 14),
                                              children: _buildChordSpans(
                                                _applyTranspose(
                                                    widget.songVersion.text,
                                                    _transpose),
                                                Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium!
                                                    .copyWith(
                                                        fontSize:
                                                            fontSize ?? 14),
                                                Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium!
                                                    .copyWith(
                                                        fontSize:
                                                            fontSize ?? 14,
                                                        color: colors.primary,
                                                        fontWeight:
                                                            FontWeight.bold),
                                              ),
                                            ),
                                          )
                                        : Text(
                                            widget.songVersion.text,
                                            textAlign: TextAlign.center,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium!
                                                .copyWith(
                                                    fontSize: fontSize ?? 14),
                                          ),
                                const SizedBox(
                                  height: 300,
                                )
                              ],
                            ),
                          )),
                    ),
                    if ((widget.songVersion.youtubeVideos?.isNotEmpty ??
                            false) &&
                        !videoIsPlaying)
                      _buildVideoPreview(widget.songVersion.youtubeVideos!),
                    if (videoIsPlaying) _miniPlayerBuilder(constraints),
                  ],
                );
              },
            ),
          ),
          orElse: () => const SizedBox.shrink(),
        );
      },
    );
  }

  String _applyTranspose(String text, int steps) {
    if (steps == 0) return text;
    final regex = RegExp(
        r'(?<![A-Za-z])(([A-H](?:#|b)?)(?:(?:maj|min|m|dim|aug|sus(?:2|4)?|add)?\d*)?(?:/([A-H](?:#|b)?))?)(?![A-Za-z])');
    return text.replaceAllMapped(regex, (m) {
      final token = m.group(1)!;
      final root = m.group(2)!;
      final bass = m.group(3);
      final preferFlatRoot = root.contains('b');
      final newRoot = _transposeRoot(root, steps, preferFlatRoot);
      var newToken = newRoot + token.substring(root.length);
      if (bass != null) {
        final preferFlatBass = bass.contains('b');
        final newBass = _transposeRoot(bass, steps, preferFlatBass);
        newToken = newToken.replaceFirst('/$bass', '/$newBass');
      }
      return newToken;
    });
  }

  String _transposeRoot(String root, int steps, bool preferFlat) {
    final german = root.startsWith('H');
    final normalized = german ? (root.replaceFirst('H', 'B')) : root;
    final sharp = [
      'C',
      'C#',
      'D',
      'D#',
      'E',
      'F',
      'F#',
      'G',
      'G#',
      'A',
      'A#',
      'B'
    ];
    final flat = [
      'C',
      'Db',
      'D',
      'Eb',
      'E',
      'F',
      'Gb',
      'G',
      'Ab',
      'A',
      'Bb',
      'B'
    ];
    int idx = sharp.indexOf(normalized);
    if (idx == -1) idx = flat.indexOf(normalized);
    if (idx == -1) return root;
    final newIdx =
        (idx + steps) % 12 < 0 ? (12 + (idx + steps) % 12) : (idx + steps) % 12;
    var out = preferFlat ? flat[newIdx] : sharp[newIdx];
    if (german) {
      if (out == 'Bb') {
        out = 'B';
      } else if (out == 'B') {
        out = 'H';
      }
    }
    return out;
  }

  bool _hasChordsFormat(String text) {
    final raw = _normalizeForDetection(text);
    final lines = raw.split('\n');
    int chordLines = 0;
    int chordTokens = 0;
    for (final l in lines) {
      if (l.trim().isEmpty) continue;
      final count = _countChordTokens(l);
      chordTokens += count;
      final tokens =
          l.trim().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).length;
      if (tokens > 0 && count >= (tokens * 0.6)) chordLines++;
    }
    return chordLines >= 2 || chordTokens >= 5;
  }

  String _normalizeForDetection(String s) {
    var t = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    t = t.replaceAll(RegExp(r'<[^>]+>'), ' ');
    return t;
  }

  int _countChordTokens(String line) {
    final tokenRe = RegExp(
        r'^[A-H](?:#|b)?(?:(?:maj|min|m|dim|aug|sus(?:2|4)?|add)?\d*)?(?:/[A-H](?:#|b)?)?$');
    final tokens = line.trim().split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    int count = 0;
    for (final t in tokens) {
      if (tokenRe.hasMatch(t)) count++;
    }
    return count;
  }

  List<TextSpan> _buildChordSpans(
      String text, TextStyle base, TextStyle chordStyle) {
    final tokenRe = RegExp(
        r'^[A-H](?:#|b)?(?:(?:maj|min|m|dim|aug|sus(?:2|4)?|add)?\d*)?(?:/[A-H](?:#|b)?)?$');
    final lines = text.split('\n');
    final spans = <TextSpan>[];
    for (int i = 0; i < lines.length; i++) {
      final parts =
          lines[i].split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
      for (int j = 0; j < parts.length; j++) {
        final isChord = tokenRe.hasMatch(parts[j]);
        spans.add(TextSpan(text: parts[j], style: isChord ? chordStyle : base));
        if (j < parts.length - 1) spans.add(TextSpan(text: ' ', style: base));
      }
      if (i < lines.length - 1) spans.add(TextSpan(text: '\n', style: base));
    }
    return spans;
  }

  String _highlightChordsHtml(String text) {
    final regex = RegExp(
        r'(?<![A-Za-z])(([A-H](?:#|b)?)(?:(?:maj|min|m|dim|aug|sus(?:2|4)?|add)?\d*)?(?:/([A-H](?:#|b)?))?)(?![A-Za-z])');
    return text.replaceAllMapped(regex, (m) {
      final token = m.group(1)!;
      return '<span class="song-chord">$token</span>';
    });
  }

  void _startAutoScroll() {
    _scrollTimer?.cancel();
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 30), (t) {
      if (!_scrollController.hasClients) return;
      final max = _scrollController.position.maxScrollExtent;
      final next = _scrollController.offset + (_scrollSpeed * 0.03);
      if (next >= max) {
        _stopAutoScroll();
        return;
      }
      _scrollController.jumpTo(next);
    });
  }

  void _stopAutoScroll() {
    _scrollTimer?.cancel();
    _scrollTimer = null;
    _autoScroll = false;
  }

  void _maybeAutoplayFirstVideo() {
    if (!mounted || _initialVideoAutoplayStarted || videoIsPlaying) {
      return;
    }
    final List<YoutubeVideo> videos =
        widget.songVersion.youtubeVideos ?? <YoutubeVideo>[];
    if (videos.isEmpty) {
      return;
    }
    final String videoId =
        YoutubeThumbnailHelper.videoIdFromInput(videos.first.link) ??
            videos.first.link;
    if (videoId.isEmpty) {
      return;
    }
    _initialVideoAutoplayStarted = true;
    unawaited(_startPlayVideo(videoId));
  }

  Widget _buildVideoPreview(List<YoutubeVideo> youtubeVideos) {
    return SizedBox(
      height: 110,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        scrollDirection: Axis.horizontal,
        children: [
          for (final video in youtubeVideos)
            VideoCard(youtubeVideo: video, onTap: _startPlayVideo),
        ],
      ),
    );
  }

  Future<void> _startPlayVideo(String videoId) async {
    if (videoId.isEmpty) {
      return;
    }
    setState(() {
      _currentVideoId = videoId;
      videoIsPlaying = true;
    });
    _controller.forward();
  }

  Widget _miniPlayerBuilder(BoxConstraints constraints) {
    final colors = Theme.of(context).colorScheme;
    final double expandedPlayerHeight =
        _calculateExpandedPlayerHeight(constraints);
    return Column(mainAxisAlignment: MainAxisAlignment.end, children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            color: colors.primary,
            onPressed: () {
              if (miniPlayerOpened) {
                _controller.reverse();
                setState(() {
                  miniPlayerOpened = false;
                });
              } else {
                _controller.forward();
                setState(() {
                  miniPlayerOpened = true;
                });
              }
            },
            icon: Icon(
                miniPlayerOpened ? Icons.arrow_downward : Icons.arrow_upward),
          ),
          IconButton(
              color: colors.primary,
              onPressed: () async {
                _controller.reverse().then((value) => setState(() {
                      videoIsPlaying = false;
                      _currentVideoId = null;
                      miniPlayerOpened = true;
                    }));
              },
              icon: const Icon(Icons.close_outlined)),
        ],
      ),
      AnimatedContainer(
        duration: const Duration(seconds: 1),
        child: Container(
          width: double.maxFinite,
          height: expandedPlayerHeight * _animation.value,
          child: _currentVideoId == null
              ? const SizedBox.shrink()
              : YoutubeEmbeddedPlayer(
                  videoId: _currentVideoId!,
                  aspectRatio: _playerAspectRatio,
                  interceptAndroidFullscreen: Platform.isAndroid,
                  persistProgress: false,
                  onFullscreenChanged: Platform.isAndroid
                      ? _handleMiniPlayerFullscreenChanged
                      : null,
                ),
        ),
      )
    ]);
  }

  void _handleMiniPlayerFullscreenChanged(bool isFullscreen) {
    if (!isFullscreen || _currentVideoId == null || _openingFullscreenVideo) {
      return;
    }

    _openingFullscreenVideo = true;
    Navigator.of(context)
        .push(
      MaterialPageRoute<void>(
        builder: (_) => YoutubeVideoPlayerScreen(videoId: _currentVideoId!),
      ),
    )
        .whenComplete(() {
      _openingFullscreenVideo = false;
    });
  }

  double _calculateExpandedPlayerHeight(BoxConstraints constraints) {
    final bool hasSongTools = widget.songVersion.isChords &&
        _hasChordsFormat(widget.songVersion.text);
    final double maxWidth = constraints.maxWidth.isFinite
        ? constraints.maxWidth
        : MediaQuery.sizeOf(context).width;
    final double aspectHeight = maxWidth / _playerAspectRatio;

    if (!constraints.maxHeight.isFinite) {
      return aspectHeight;
    }

    final double reservedHeight = _miniPlayerHeaderHeight +
        _minimumScrollableContentHeight +
        (hasSongTools ? 68 : 0);

    return math.max(
      0,
      math.min(aspectHeight, constraints.maxHeight - reservedHeight),
    );
  }
}
