import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:async';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/helpers/app_toast.dart';
import 'package:icoc/core/helpers/insights_share_helper.dart';
import 'package:icoc/core/helpers/youtube_thumbnail_helper.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/domain/model/insights/post.dart';
import 'package:icoc/domain/model/insights/post_type.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/insights/insights_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_event.dart';
import 'package:icoc/presentation/bloc/insights/insights_state.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_bloc.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_event.dart';
import 'package:icoc/presentation/bloc/insights_comments/insights_comments_state.dart';
import 'package:icoc/presentation/screen/insights/widget/bottom_sheet_insights_filter.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_comments_section.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_comment_input.dart';
import 'package:icoc/presentation/screen/insights/widget/insight_feed_item.dart';
import 'package:icoc/presentation/widget/animated_filter_button.dart';
import 'package:icoc/presentation/widget/section_title.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';
import 'package:icoc/presentation/widget/youtube_video_player_screen.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _feedViewportKey = GlobalKey();
  final Map<String, GlobalKey> _mediaKeys = <String, GlobalKey>{};
  InsightsCommentsBloc? _commentsBloc;
  String? _commentsPostId;
  String? _lastSubmittedCommentId;
  List<Post> _renderedPosts = const <Post>[];
  bool _centerDetectionScheduled = false;
  String? _activeVideoPostId;
  String? _preparedVideoPostId;
  Timer? _videoActivationTimer;
  String? _pendingVideoPostId;
  bool _showLikedOnly = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scheduleCenteredVideoDetection);
    _ensureInsightsLoaded();
    // Fire for re-entry when posts are already loaded
    context.read<InsightsBloc>().state.maybeWhen(
          loaded: (_, __, ___, ____, _____, ______, _______) => context
              .read<InsightsBloc>()
              .add(const InsightsEvent.screenOpened()),
          orElse: () {},
        );
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _silentRefreshIfLoaded());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scheduleCenteredVideoDetection);
    _videoActivationTimer?.cancel();
    _commentsBloc?.close();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    context
        .read<InsightsBloc>()
        .add(const InsightsEvent.fetchAvailableLanguagesAndPosts());
  }

  void _ensureInsightsLoaded() {
    final InsightsState state = context.read<InsightsBloc>().state;
    state.maybeWhen(
      initial: () => _refresh(),
      orElse: () {},
    );
  }

  void _silentRefreshIfLoaded() {
    final InsightsState state = context.read<InsightsBloc>().state;
    state.maybeWhen(
      loaded: (List<Post> posts, List<String> _, Map<String, bool> __,
              Set<String> ___, Set<String> ____, int _____, String? ______) =>
          context.read<InsightsBloc>().add(
                const InsightsEvent.fetchAvailableLanguagesAndPosts(
                  silent: true,
                ),
              ),
      orElse: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: SectionTitle('Insights'.tr()),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => setState(() {
              _showLikedOnly = !_showLikedOnly;
            }),
            tooltip: _showLikedOnly
                ? 'insights_show_all_posts'.tr()
                : 'insights_show_liked_only'.tr(),
            isSelected: _showLikedOnly,
            color: _showLikedOnly
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurface,
            icon: const Icon(Icons.favorite_border),
            selectedIcon: const Icon(Icons.favorite),
          ),
          AnimatedFilterIconButton(
            tooltip: 'Filter languages'.tr(),
            shouldAnimate: StorageKeys.shouldWallFilterAnimate,
            shouldAnimateForever: getIt<InsightsUserLanguagesHandler>()
                .getActiveLanguages()
                .isEmpty,
            onTap: () => showLangFilter(context),
          ),
        ],
      ),
      body: BlocConsumer<InsightsBloc, InsightsState>(
        listener: (BuildContext context, InsightsState state) {
          state.maybeWhen(
            loaded: (
              List<Post> posts,
              List<String> __,
              Map<String, bool> ___,
              Set<String> ____,
              Set<String> _____,
              int ______,
              String? actionMessage,
            ) {
              context
                  .read<InsightsBloc>()
                  .add(const InsightsEvent.screenOpened());
              if (actionMessage != null && actionMessage.isNotEmpty) {
                AppToast.show(
                  context,
                  title: 'Insights'.tr(),
                  body: actionMessage,
                );
              }
            },
            orElse: () {},
          );
        },
        builder: (BuildContext context, InsightsState state) {
          return state.when(
            initial: _buildPending,
            loading: _buildPending,
            error: (message) => _InsightsEmptyState(
              onRefresh: _refresh,
              icon: Icons.error_outline,
              title: 'Error'.tr(),
              subtitle: message,
              actionLabel: 'comments_retry'.tr(),
              onAction: _refresh,
            ),
            loaded: (
              List<Post> posts,
              List<String> availableLanguages,
              Map<String, bool> selectedLanguages,
              Set<String> likedPostIds,
              Set<String> busyPostIds,
              int unreadCount,
              String? _,
            ) {
              assert(unreadCount >= 0);
              final List<Post> visiblePosts = _showLikedOnly
                  ? posts
                      .where((Post post) => likedPostIds.contains(post.id))
                      .toList()
                  : posts;

              _syncRenderedPosts(
                  availableLanguages.isEmpty ? const [] : visiblePosts);
              if (availableLanguages.isEmpty) {
                return _InsightsEmptyState(
                  onRefresh: _refresh,
                  title: 'There is nothing here yet!'.tr(),
                  actionLabel: 'comments_refresh'.tr(),
                  onAction: _refresh,
                );
              }
              if (posts.isEmpty) {
                return _InsightsEmptyState(
                  onRefresh: _refresh,
                  icon: Icons.filter_alt_outlined,
                  title: 'There is nothing here yet!'.tr(),
                  subtitle: 'Add more languages in the filter.'.tr(),
                  actionLabel: 'Filter languages'.tr(),
                  onAction: () => showLangFilter(context),
                );
              }
              if (visiblePosts.isEmpty) {
                return _buildEmptyLikes();
              }

              return RefreshIndicator.adaptive(
                onRefresh: () async => _refresh(),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (ScrollNotification notification) {
                    _scheduleCenteredVideoDetection();
                    return false;
                  },
                  child: ListView.builder(
                    key: _feedViewportKey,
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom),
                    itemCount: visiblePosts.length,
                    itemBuilder: (BuildContext context, int index) {
                      final Post post = visiblePosts[index];
                      return InsightFeedItem(
                        mediaKey: _mediaKeys[post.id],
                        post: post,
                        isLiked: likedPostIds.contains(post.id),
                        isBusy: busyPostIds.contains(post.id),
                        autoplayVideo: _activeVideoPostId == post.id,
                        prepareVideo: _preparedVideoPostId == post.id ||
                            _activeVideoPostId == post.id,
                        onLike: () => context
                            .read<InsightsBloc>()
                            .add(InsightsEvent.toggleLike(post.id)),
                        onComment: () =>
                            _openCommentsBottomSheet(context, post),
                        onShare: () => _sharePost(post),
                        onOpenDetails: () => _openPost(post),
                        onPlayVideo: () => _playVideo(post),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPending() => _showLikedOnly
      ? _buildEmptyLikes()
      : const Center(child: CircularProgressIndicator.adaptive());

  Widget _buildEmptyLikes() => _InsightsEmptyState(
        onRefresh: _refresh,
        icon: Icons.favorite_border,
        title: 'insights_no_liked_title'.tr(),
        subtitle: 'insights_no_liked_subtitle'.tr(),
        actionLabel: 'insights_show_all_posts'.tr(),
        onAction: () => setState(() => _showLikedOnly = false),
      );

  void _openPost(Post post) {
    context.go('/$INSIGHTS/$ONE_INSIGHT_SCREEN', extra: post);
  }

  void _openCommentsBottomSheet(BuildContext context, Post post) {
    _ensureCommentsBloc(post.id);
    showInsightComments(
      context,
      bloc: _commentsBloc!,
      postId: post.id,
      onSubmit: (sheet, text) => _submitComment(sheet, post.id, text),
      listener: (sheet, state) => state.mapOrNull<void>(loaded: (value) {
        final message = value.actionMessage;
        if (message != null && message.isNotEmpty) {
          AppToast.show(sheet, title: 'comments_title'.tr(), body: message);
        }
        final id = value.lastSubmittedCommentId;
        if (id != null && id != _lastSubmittedCommentId) {
          _lastSubmittedCommentId = id;
          context
              .read<InsightsBloc>()
              .add(InsightsEvent.refreshSinglePost(post.id));
        }
      }),
    );
  }

  void _ensureCommentsBloc(String postId) {
    if (_commentsPostId == postId && _commentsBloc != null) {
      return;
    }
    _commentsBloc?.close();
    _commentsPostId = postId;
    _commentsBloc = getIt<InsightsCommentsBloc>()
      ..add(InsightsCommentsEvent.fetch(postId));
  }

  Future<void> _submitComment(
    BuildContext context,
    String postId,
    String text,
  ) async {
    final String? displayName = await ensureInsightDisplayName(context);
    if (displayName == null || displayName.isEmpty) {
      return;
    }
    _commentsBloc?.add(
      InsightsCommentsEvent.submit(
        postId: postId,
        text: text,
        displayName: displayName,
      ),
    );
  }

  Future<void> _sharePost(Post post) async {
    final String shareContent = _buildShareContent(post);

    await SharePlus.instance.share(ShareParams(text: shareContent));
    if (!mounted) {
      return;
    }
    context.read<InsightsBloc>().add(InsightsEvent.shareTapped(post.id));
  }

  void _playVideo(Post post) {
    final String? videoId = YoutubeThumbnailHelper.resolveVideoId(
      youtubeId: post.youtubeId,
      articleUrl: post.articleUrl,
    );
    if (videoId == null || videoId.isEmpty) {
      _openPost(post);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => YoutubeVideoPlayerScreen(videoId: videoId),
      ),
    );
  }

  String _buildShareContent(Post post) {
    return InsightsShareHelper.buildShareContent(post);
  }

  void _syncRenderedPosts(List<Post> posts) {
    _renderedPosts = posts;
    final Set<String> postIds = posts.map((Post post) => post.id).toSet();
    _mediaKeys
        .removeWhere((String key, GlobalKey value) => !postIds.contains(key));
    for (final Post post in posts) {
      _mediaKeys.putIfAbsent(post.id, GlobalKey.new);
    }
    _scheduleCenteredVideoDetection();
  }

  void _scheduleCenteredVideoDetection() {
    if (_centerDetectionScheduled) {
      return;
    }
    _centerDetectionScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerDetectionScheduled = false;
      if (!mounted) {
        return;
      }
      _updateCenteredVideoPost();
    });
  }

  void _updateCenteredVideoPost() {
    final BuildContext? viewportContext = _feedViewportKey.currentContext;
    if (viewportContext == null) {
      // The filter can remove the list. Clear playback after layout, never during build.
      _setPreparedVideoPostId(null);
      _scheduleVideoActivation(null);
      return;
    }
    final RenderObject? viewportRenderObject =
        viewportContext.findRenderObject();
    if (viewportRenderObject is! RenderBox ||
        !viewportRenderObject.attached ||
        !viewportRenderObject.hasSize) {
      _setActiveVideoPostId(null);
      return;
    }

    final double viewportHeight = viewportRenderObject.size.height;
    final double viewportCenterY = viewportHeight / 2;
    final double activationBand = viewportHeight * 0.18;
    final double preparationBand = viewportHeight * 0.34;
    String? bestPostId;
    String? preparedPostId;
    double bestDistance = double.infinity;
    double bestPreparationDistance = double.infinity;

    for (final Post post in _renderedPosts.where(
      (Post value) =>
          value.type == PostType.video &&
          YoutubeThumbnailHelper.isShortsUrl(value.articleUrl),
    )) {
      final BuildContext? itemContext = _mediaKeys[post.id]?.currentContext;
      if (itemContext == null) {
        continue;
      }
      final RenderObject? itemRenderObject = itemContext.findRenderObject();
      if (itemRenderObject is! RenderBox ||
          !itemRenderObject.attached ||
          !itemRenderObject.hasSize) {
        continue;
      }

      final Offset offset = itemRenderObject.localToGlobal(
        Offset.zero,
        ancestor: viewportRenderObject,
      );
      final double itemTop = offset.dy;
      final double itemBottom = itemTop + itemRenderObject.size.height;
      final double visibleTop = itemTop.clamp(0.0, viewportHeight);
      final double visibleBottom = itemBottom.clamp(0.0, viewportHeight);
      final double visibleHeight = visibleBottom - visibleTop;
      final double visibleRatio = visibleHeight / itemRenderObject.size.height;
      if (visibleRatio < 0.6) {
        continue;
      }

      final double itemMidpoint = itemTop + (itemRenderObject.size.height / 2);
      final double distance = (itemMidpoint - viewportCenterY).abs();
      if (distance <= preparationBand && distance < bestPreparationDistance) {
        bestPreparationDistance = distance;
        preparedPostId = post.id;
      }
      if (distance > activationBand) {
        continue;
      }
      if (distance < bestDistance) {
        bestDistance = distance;
        bestPostId = post.id;
      }
    }

    _setPreparedVideoPostId(preparedPostId);
    _scheduleVideoActivation(bestPostId);
  }

  void _scheduleVideoActivation(String? postId) {
    if (postId == null) {
      _pendingVideoPostId = null;
      _videoActivationTimer?.cancel();
      _setActiveVideoPostId(null);
      return;
    }
    if (_activeVideoPostId == postId) {
      _pendingVideoPostId = null;
      _videoActivationTimer?.cancel();
      return;
    }
    if (_pendingVideoPostId == postId) {
      return;
    }
    _pendingVideoPostId = postId;
    _videoActivationTimer?.cancel();
    _videoActivationTimer = Timer(
      const Duration(milliseconds: 220),
      () {
        if (!mounted || _pendingVideoPostId != postId) {
          return;
        }
        _setActiveVideoPostId(postId);
      },
    );
  }

  void _setActiveVideoPostId(String? postId) {
    if (_activeVideoPostId == postId) {
      return;
    }
    setState(() {
      _activeVideoPostId = postId;
    });
  }

  void _setPreparedVideoPostId(String? postId) {
    if (_preparedVideoPostId == postId) {
      return;
    }
    setState(() {
      _preparedVideoPostId = postId;
    });
  }
}

Future<void> showLangFilter(BuildContext context) => showLanguageFilter(
    context,
    BlocProvider.value(
        value: context.read<InsightsBloc>(),
        child: const BottomSheetInsightsFilter()));

class _InsightsEmptyState extends StatelessWidget {
  const _InsightsEmptyState({
    required this.onRefresh,
    required this.title,
    required this.onAction,
    required this.actionLabel,
    this.icon = Icons.perm_media_outlined,
    this.subtitle,
  });

  final Future<void> Function() onRefresh;
  final String title;
  final String? subtitle;
  final String actionLabel;
  final VoidCallback onAction;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 44, color: theme.colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 8),
                    Text(subtitle!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                      onPressed: onAction,
                      child: Text(actionLabel, textAlign: TextAlign.center)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
