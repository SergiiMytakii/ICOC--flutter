import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/core/helpers/app_toast.dart';
import 'package:icoc/core/helpers/error_logger.dart';

import 'package:icoc/core/helpers/youtube_thumbnail_helper.dart';
import 'package:icoc/domain/model/youtube_video/youtube_video.dart';

class VideoCard extends StatelessWidget {
  const VideoCard({super.key, required this.youtubeVideo, required this.onTap});

  final YoutubeVideo youtubeVideo;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final videoId = getVideoId(context, youtubeVideo.link);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: GestureDetector(
        onTap: () => onTap(videoId),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Image.network(
                youtubeVideo.thumbnail ??
                    YoutubeThumbnailHelper.thumbnailForVideoId(videoId),
                errorBuilder: (context, error, stackTrace) => Image.asset(
                  'assets/images/logo_icoc_drawer.png',
                  width: 160,
                  height: 90,
                  fit: BoxFit.cover,
                ),
                height: 90,
                width: 160,
                fit: BoxFit.cover,
              ),
              PositionedDirectional(
                start: 6,
                top: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.76),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      youtubeVideo.lang.name.toUpperCase(),
                      style: Theme.of(context).textTheme.labelMedium!.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String getVideoId(
    BuildContext context,
    String link,
  ) {
    //if you use Youtube_player or youtube iFrame player
    if (link.isNotEmpty && link.contains('yout')) {
      try {
        return YoutubeThumbnailHelper.videoIdFromInput(link) ?? '';
      } on Exception catch (e, stackTrace) {
        logError(e, stackTrace);
        AppToast.show(context,
            title: 'Error'.tr(), body: 'Can not play video'.tr());
        return '';
      }
    } else {
      return link;
    }
  }
}
