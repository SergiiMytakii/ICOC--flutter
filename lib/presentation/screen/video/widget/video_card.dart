import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/core/helpers/app_toast.dart';
import 'package:icoc/core/helpers/error_logger.dart';
import 'package:icoc/core/helpers/youtube_thumbnail_helper.dart';
import 'package:icoc/domain/model/youtube_video/youtube_video.dart';
import 'package:icoc/core/routes/app_routes.dart';

class VideoCard extends StatelessWidget {
  const VideoCard(
      {super.key, required this.youtubeVideos, required this.playlistName});

  final YoutubeVideo youtubeVideos;
  final String? playlistName;

  String getVideoId(BuildContext context) {
    final link = youtubeVideos.link;
    if (!link.contains('yout')) return link;
    try {
      return YoutubeThumbnailHelper.videoIdFromInput(link) ?? '';
    } on Exception catch (e, stackTrace) {
      AppToast.show(context,
          title: 'Error'.tr(), body: 'Can not play video'.tr());
      logError(e, stackTrace);
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final thumbnail = youtubeVideos.thumbnail;
    if (thumbnail == null) return const SizedBox.shrink();
    final videoId = getVideoId(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go(
          '/$VIDEO/$LIST_VIDEOS_SCREEN/${youtubeVideos.playlistId}/$VIDEO_PLAYER/$videoId',
          extra: playlistName,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  thumbnail,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => ColoredBox(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(Icons.broken_image_outlined,
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.play_circle_outline,
                    color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    youtubeVideos.title?.trim().isNotEmpty == true
                        ? youtubeVideos.title!
                        : 'Video'.tr(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium!.copyWith(
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
