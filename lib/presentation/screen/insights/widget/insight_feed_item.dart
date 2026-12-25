import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/core/helpers/youtube_thumbnail_helper.dart';
import 'package:icoc/domain/model/insights/post.dart';
import 'package:icoc/domain/model/insights/post_type.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_actions_row.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_inline_youtube_player.dart';

const _mediaBackdrop = Color(0xD90B1428);

class InsightFeedItem extends StatefulWidget {
  const InsightFeedItem({
    super.key,
    this.mediaKey,
    required this.post,
    required this.isLiked,
    required this.isBusy,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onOpenDetails,
    required this.onPlayVideo,
    this.expandCaption = false,
    this.showCommentPreview = true,
    this.autoplayVideo = false,
    this.prepareVideo = false,
  });

  final Key? mediaKey;
  final Post post;
  final bool isLiked;
  final bool isBusy;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onOpenDetails;
  final VoidCallback onPlayVideo;
  final bool expandCaption;
  final bool showCommentPreview;
  final bool autoplayVideo;
  final bool prepareVideo;

  @override
  State<InsightFeedItem> createState() => _InsightFeedItemState();
}

class _InsightFeedItemState extends State<InsightFeedItem> {
  late final PageController _pageController;
  int _currentMediaIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(covariant InsightFeedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.id != widget.post.id) {
      _currentMediaIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final post = widget.post;
    final title = post.title?.trim() ?? '';
    final content = post.content?.trim() ?? '';
    final isText = post.type == PostType.text;
    return Material(
      color: theme.colorScheme.surface,
      child: InkWell(
        onTap: isText && !widget.expandCaption ? widget.onOpenDetails : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.type != PostType.video) ...[
              const SizedBox(height: 10),
              _buildHeader(context),
              const SizedBox(height: 10),
            ],
            _buildMedia(context),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InsightActionsRow(
                isLiked: widget.isLiked,
                isBusy: widget.isBusy,
                onLike: widget.onLike,
                onComment: widget.onComment,
                onShare: widget.onShare,
                likes: post.likes,
                shares: post.shares,
                comments: widget.showCommentPreview ? post.commentsCount : 0,
                showCommentButton: post.allowComments,
              ),
            ),
            if (title.isNotEmpty || content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title.isNotEmpty)
                      Text(title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 17,
                            height: 1.3,
                          )),
                    if (title.isNotEmpty && content.isNotEmpty)
                      const SizedBox(height: 6),
                    if (content.isNotEmpty)
                      Text(content,
                          maxLines: widget.expandCaption ? null : 4,
                          overflow: widget.expandCaption
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(height: 1.45)),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(_formatDate(post.createdAt),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, {bool overVideo = false}) {
    final ThemeData theme = Theme.of(context);
    final String avatarUrl = widget.post.author.avatarUrl.trim();
    final authorName = Text(
      widget.post.author.name,
      maxLines: overVideo ? 1 : null,
      overflow: overVideo ? TextOverflow.ellipsis : null,
      style: theme.textTheme.titleSmall?.copyWith(
        color: overVideo ? Colors.white : null,
        fontWeight: FontWeight.w700,
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: overVideo
                ? const Color(0xFF25334C)
                : theme.colorScheme.surfaceContainerHighest,
            backgroundImage:
                avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
            child: avatarUrl.isEmpty
                ? Text(
                    widget.post.author.name.isNotEmpty
                        ? widget.post.author.name.characters.first.toUpperCase()
                        : '?',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(color: overVideo ? Colors.white : null),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overVideo)
                  Tooltip(
                    message: widget.post.author.name,
                    triggerMode: TooltipTriggerMode.tap,
                    excludeFromSemantics: true,
                    child: authorName,
                  )
                else
                  authorName,
                Text(
                  widget.post.language.toUpperCase(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: overVideo
                        ? Colors.white
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (!widget.expandCaption)
            IconButton(
              tooltip: 'open_post'.tr(),
              onPressed: widget.onOpenDetails,
              color: overVideo ? Colors.white : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
        ],
      ),
    );
  }

  Widget _buildMedia(BuildContext context) {
    return KeyedSubtree(
      key: widget.mediaKey,
      child: switch (widget.post.type) {
        PostType.video => _buildVideo(context),
        PostType.image => _buildImageCarousel(context),
        PostType.text => const SizedBox.shrink(),
      },
    );
  }

  Widget _buildVideo(BuildContext context) {
    final bool isShorts = YoutubeThumbnailHelper.isShortsUrl(
      widget.post.articleUrl,
    );
    final String? videoId = YoutubeThumbnailHelper.resolveVideoId(
      youtubeId: widget.post.youtubeId,
      articleUrl: widget.post.articleUrl,
    );
    final String? thumbnailUrl = YoutubeThumbnailHelper.resolveThumbnailUrl(
      thumbnailUrl: widget.post.thumbnailUrl,
      youtubeId: widget.post.youtubeId,
      articleUrl: widget.post.articleUrl,
    );
    final double aspectRatio = widget.post.aspectRatioForIndex(
      0,
      fallback: isShorts ? (9 / 16) : (16 / 9),
    );

    final inline = isShorts && (widget.autoplayVideo || widget.prepareVideo);
    final hasVideo = videoId != null && videoId.isNotEmpty;
    if (hasVideo && inline) {
      return InsightInlineYoutubePlayer(
        videoId: videoId,
        aspectRatio: aspectRatio,
        thumbnailUrl: thumbnailUrl,
        isActive: widget.autoplayVideo,
        shouldPrepare: widget.prepareVideo || widget.autoplayVideo,
        onTap: widget.onPlayVideo,
        byline: _videoHeader(context),
      );
    }

    return GestureDetector(
      onTap: hasVideo ? widget.onPlayVideo : null,
      child: Stack(
        children: [
          AspectRatio(
            aspectRatio: aspectRatio,
            child: hasVideo && thumbnailUrl != null
                ? Image.network(thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _mediaPlaceholder(context))
                : _mediaPlaceholder(context),
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, size) =>
                  _videoOverlay(context, size, hasVideo),
            ),
          ),
        ],
      ),
    );
  }

  Widget _videoOverlay(
      BuildContext context, BoxConstraints size, bool preview) {
    // Keep a touch target below the byline, or use one row on shallow frames.
    final textHeight = MediaQuery.textScalerOf(context).scale(36);
    if (size.maxHeight < 46 + textHeight + kMinInteractiveDimension) {
      return Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: ColoredBox(color: Color(0xB30B1428))),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: size.maxWidth,
              child: Row(
                children: [
                  if (preview)
                    IconButton(
                      tooltip: 'insights_play'.tr(),
                      onPressed: widget.onPlayVideo,
                      color: Colors.white,
                      icon: const Icon(Icons.play_arrow_rounded, size: 32),
                    ),
                  Expanded(child: _buildHeader(context, overVideo: true)),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        _videoHeader(context),
        if (preview)
          const Expanded(
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: _playIcon),
            ),
          ),
      ],
    );
  }

  static const _playIcon = Padding(
    padding: EdgeInsets.only(bottom: 12),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: _mediaBackdrop,
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: EdgeInsets.all(18),
        child: Icon(
          Icons.play_arrow_rounded,
          size: 34,
          color: Colors.white,
        ),
      ),
    ),
  );

  Widget _videoHeader(BuildContext context) {
    const navy = Color(0xFF0B1428);
    // Keep YouTube's transient title behind the entire byline, even at large text sizes.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: navy,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _buildHeader(context, overVideo: true),
          ),
        ),
        const IgnorePointer(
          child: SizedBox(
            height: 40,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [navy, Color(0x000B1428)],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImageCarousel(BuildContext context) {
    final List<String> mediaUrls = widget.post.mediaUrls;
    final double aspectRatio = widget.post.aspectRatioForIndex(
      _currentMediaIndex,
    );

    return Stack(
      children: [
        AspectRatio(
          aspectRatio: aspectRatio,
          child: PageView.builder(
            controller: _pageController,
            itemCount: mediaUrls.length,
            onPageChanged: (int index) {
              if (_currentMediaIndex == index) {
                return;
              }
              setState(() => _currentMediaIndex = index);
            },
            itemBuilder: (BuildContext context, int index) {
              return GestureDetector(
                onTap: widget.onOpenDetails,
                child: Image.network(
                  mediaUrls[index],
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _mediaPlaceholder(context),
                ),
              );
            },
          ),
        ),
        if (mediaUrls.length > 1)
          Positioned(
            top: 12,
            right: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _mediaBackdrop,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(
                  '${_currentMediaIndex + 1}/${mediaUrls.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        if (mediaUrls.length > 1)
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: _mediaBackdrop,
                    borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 5,
                    runSpacing: 4,
                    children: List.generate(mediaUrls.length, (index) {
                      final active = index == _currentMediaIndex;
                      return Container(
                        width: active ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active ? Colors.white : Colors.white60,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _mediaPlaceholder(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(
        child: Icon(Icons.image_not_supported_outlined),
      ),
    );
  }

  String _formatDate(DateTime dateTime) {
    final DateTime local = dateTime.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }
}
