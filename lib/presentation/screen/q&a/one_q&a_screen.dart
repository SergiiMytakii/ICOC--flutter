import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_html/flutter_html.dart' as html;
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/helpers/bible_reference_link_handler.dart';
import 'package:icoc/core/helpers/convert_languages_enum.dart';
import 'package:icoc/core/helpers/qanda_share_helper.dart';
import 'package:icoc/core/helpers/youtube_thumbnail_helper.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/q&a/q&a_model.dart';
import 'package:icoc/domain/repository/q&a_repository.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/font_size_bloc/font_size_bloc.dart';
import 'package:icoc/presentation/bloc/q&a_bloc/one_q&a/one_q&a_bloc.dart';
import 'package:icoc/presentation/widget/custom_refresh_indicator.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/presentation/widget/font_size_adjust_bottom_sheet.dart';
import 'package:icoc/presentation/widget/loading.dart';
import 'package:icoc/presentation/widget/scale_text.dart';
import 'package:icoc/presentation/widget/reading_styles.dart';
import 'package:icoc/presentation/widget/section_title.dart';

class OneQandAScreen extends StatefulWidget {
  const OneQandAScreen({
    super.key,
    this.article,
    this.articleId,
    this.langCode,
  });

  final QandAModel? article;
  final int? articleId;
  final String? langCode;

  @override
  State<OneQandAScreen> createState() => _OneQandAScreenState();
}

class _OneQandAScreenState extends State<OneQandAScreen>
    with WidgetsBindingObserver {
  late final ScrollController _scrollController;
  double _lastOffset = 0;
  bool _restored = false;
  String? _lastRawHtml;
  String? _lastLinkedHtml;
  String? _lastLangHint;
  bool _isResolvingArticle = false;
  String? _resolveErrorMessage;
  QandAModel? _resolvedArticle;

  QandAModel? get _currentArticle => _resolvedArticle ?? widget.article;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      _lastOffset = _scrollController.offset;
    });
    WidgetsBinding.instance.addObserver(this);
    _getArticle();
  }

  @override
  void dispose() {
    _saveReadingPosition();
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveReadingPosition();
    }
  }

  Future<void> _getArticle() async {
    setState(() {
      _isResolvingArticle = true;
      _resolveErrorMessage = null;
    });

    final QandAModel? article = await _resolveArticleForOpen();
    if (!mounted) {
      return;
    }
    if (article == null) {
      setState(() {
        _isResolvingArticle = false;
        _resolveErrorMessage = 'Article content not found'.tr();
      });
      return;
    }

    _resolvedArticle = article;
    setState(() {
      _isResolvingArticle = false;
      _resolveErrorMessage = null;
    });

    getIt<OneQandABloc>().add(OneQandAEvent.requested(article));
  }

  Future<QandAModel?> _resolveArticleForOpen() async {
    if (widget.article != null) {
      return widget.article;
    }

    final int? articleId = widget.articleId;
    if (articleId == null) {
      return null;
    }

    final QandARepository repository = getIt<QandARepository>();
    final Languages preferredLang = convertLanguagesEnum(
      (widget.langCode ?? context.locale.languageCode).toLowerCase(),
    );

    final primaryResult = await repository.getArticles(lang: preferredLang);
    final QandAModel? primaryMatch = primaryResult.fold(
      (_) => null,
      (List<QandAModel> articles) => _findById(articles, articleId),
    );
    if (primaryMatch != null) {
      return primaryMatch;
    }

    final fallbackResult = await repository.getArticles();
    return fallbackResult.fold(
      (_) => null,
      (List<QandAModel> articles) => _findById(articles, articleId),
    );
  }

  QandAModel? _findById(List<QandAModel> articles, int articleId) {
    for (final QandAModel article in articles) {
      if (article.id == articleId) {
        return article;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final FontSizeAdjustBottomSheet fontSizeAdjust = FontSizeAdjustBottomSheet(
      context: context,
      color: Theme.of(context).colorScheme.primary,
    );

    return Scaffold(
      appBar: AppBar(
        title: SectionTitle('drawer_q_and_a'.tr(), compact: true),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Share'.tr(),
            icon: const Icon(Icons.share),
            onPressed: _currentArticle == null
                ? null
                : () => _shareArticle(_currentArticle!),
          ),
          IconButton(
            tooltip: 'Font size'.tr(),
            icon: const Icon(Icons.text_fields_outlined),
            onPressed: () => fontSizeAdjust.bottomSheet(),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isResolvingArticle) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (_resolveErrorMessage != null) {
      return RefreshIndicator.adaptive(
        onRefresh: _getArticle,
        child: ListView(
          children: [
            ErrorTextOnScreen(message: _resolveErrorMessage!),
          ],
        ),
      );
    }

    return BlocBuilder<OneQandABloc, OneQandAState>(
      builder: (BuildContext context, OneQandAState state) {
        return state.when(
          initial: () => const SizedBox(),
          loading: () => CustomRefreshIndicator(onRefresh: _getArticle),
          translating: () => Container(
            padding: const EdgeInsets.all(16),
            height: 700,
            child: Column(
              children: [
                Loading(),
                Text(
                  'We are translating the article... It takes a bit more time'
                      .tr(),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          success: (QandAModel article) {
            _resolvedArticle = article;
            return SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  controller: _scrollController,
                  child: BlocBuilder<FontSizeBloc, FontSizeState>(
                    builder: (BuildContext context, FontSizeState state) {
                      _tryRestore();
                      return state.maybeWhen(
                        success: (double? fontSize) {
                          final theme = Theme.of(context);
                          final body = theme.textTheme.bodyMedium!.copyWith(
                            fontSize: fontSize ?? 14,
                            height: 1.5,
                          );
                          final heading = body.copyWith(
                            fontSize: (body.fontSize ?? 14) + 3,
                            fontWeight: FontWeight.bold,
                          );
                          final metadata = body.copyWith(
                              color: theme.colorScheme.onSurfaceVariant);
                          return ScaleText(
                            fontSize: fontSize ?? 14,
                            child: SelectionArea(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Question:'.tr(),
                                    style: heading,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    article.question,
                                    style: body,
                                  ),
                                  const Divider(height: 32),
                                  Text(
                                    'Answer:'.tr(),
                                    style: heading,
                                  ),
                                  const SizedBox(height: 10),
                                  if (article.answer.startsWith('<'))
                                    html.Html(
                                      data: _prepareAnswerHtml(
                                        article.answer,
                                        langHint: article.lang.name,
                                      ),
                                      onLinkTap: (String? url, __, ___) async {
                                        final bool handled =
                                            await BibleReferenceLinkHandler
                                                .handleLinkTap(
                                          context,
                                          url: url,
                                          langHint: article.lang.name,
                                        );
                                        if (handled) {
                                          return;
                                        }
                                        final Uri? uri =
                                            Uri.tryParse(url ?? '');
                                        if (uri != null) {
                                          launchUrl(uri);
                                        }
                                      },
                                      style: readingStyles(
                                          context, fontSize ?? 14),
                                    )
                                  else
                                    Text(
                                      article.answer,
                                      style: body,
                                    ),
                                  if (article.youtubeLink != null)
                                    _buildYoutubeLink(article, context, body),
                                  const SizedBox(height: 20),
                                  if (article.date != null)
                                    Text(
                                      '${'Date:'.tr()} ${article.date}',
                                      style: metadata,
                                    ),
                                  if (article.author != null)
                                    Text(
                                      '${'Author:'.tr()} ${article.author}',
                                      style: metadata,
                                    ),
                                  if (article.translatedBy != null)
                                    Text(
                                      '${'Translated by:'.tr()} ${article.translatedBy}',
                                      style: metadata,
                                    ),
                                  if (article.source != null)
                                    _buildActiveLink(
                                      labelStyle: metadata,
                                      label: 'Source:'.tr(),
                                      url: article.source!,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                        orElse: () => const SizedBox.shrink(),
                      );
                    },
                  ),
                ));
          },
          error: (String message) => RefreshIndicator.adaptive(
            onRefresh: _getArticle,
            child: ListView(
              children: [
                ErrorTextOnScreen(message: message),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _shareArticle(QandAModel article) async {
    final String shareContent = QandAShareHelper.buildShareContent(article);
    await SharePlus.instance.share(ShareParams(text: shareContent));
  }

  String _prepareAnswerHtml(String rawHtml, {required String langHint}) {
    if (_lastRawHtml == rawHtml &&
        _lastLinkedHtml != null &&
        _lastLangHint == langHint) {
      return _lastLinkedHtml!;
    }

    final String linked =
        BibleReferenceLinkHandler.preprocessHtml(rawHtml, langHint: langHint);
    _lastRawHtml = rawHtml;
    _lastLinkedHtml = linked;
    _lastLangHint = langHint;
    return linked;
  }

  TextStyle _linkStyle(TextStyle body) {
    final accent = Theme.of(context).colorScheme.primary;
    return body.copyWith(
      color: accent,
      decoration: TextDecoration.underline,
      decorationColor: accent,
    );
  }

  Widget _buildYoutubeLink(
      QandAModel article, BuildContext context, TextStyle body) {
    return InkWell(
      onTap: () {
        final String videoId =
            YoutubeThumbnailHelper.videoIdFromInput(article.youtubeLink!) ?? '';
        context.go('/$Q_AND_ANSVERS/$Q_AND_A_VIDEO_PLAYER/$videoId');
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Icon(Icons.play_circle_outline,
              color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(article.youtubeLink!, style: _linkStyle(body))),
        ]),
      ),
    );
  }

  Widget _buildActiveLink({
    required TextStyle labelStyle,
    required String label,
    required String url,
  }) {
    return InkWell(
      onTap: () async {
        final String urlString = url.toLowerCase();
        final Uri uri = urlString.startsWith('http')
            ? Uri.parse(urlString)
            : Uri.parse('https://$urlString');

        if (await canLaunchUrl(uri)) {
          launchUrl(uri);
        }
      },
      child: Text.rich(TextSpan(
        text: '$label ',
        style: labelStyle,
        children: [TextSpan(text: url, style: _linkStyle(labelStyle))],
      )),
    );
  }

  void _saveReadingPosition() {
    final QandAModel? article = _currentArticle;
    if (article == null) {
      return;
    }
    getIt<LocalCache>().saveMap(StorageKeys.qAndAReadPosition, {
      'articleId': article.id,
      'offset': _lastOffset,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void _tryRestore() {
    if (_restored) {
      return;
    }
    final QandAModel? article = _currentArticle;
    if (article == null) {
      return;
    }
    final Map<String, dynamic>? map =
        getIt<LocalCache>().getMap(StorageKeys.qAndAReadPosition);
    final dynamic articleId = map?['articleId'];
    final double offset =
        (map?['offset'] is num) ? (map?['offset'] as num).toDouble() : 0.0;
    if (articleId == article.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(offset);
          _restored = true;
        }
      });
    }
  }
}
