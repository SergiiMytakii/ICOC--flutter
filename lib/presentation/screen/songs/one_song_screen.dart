import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/core/helpers/app_toast.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:icoc/core/helpers/language_display_helper.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/favorite_song_status_bloc/favorite_songs_status_bloc.dart';
import 'package:icoc/presentation/bloc/favorite_songs_list_bloc/favorite_songs_bloc.dart';
import 'package:icoc/core/helpers/extract_text_from_html.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/screen/songs/widget/no_chords_tab.dart';
import 'package:icoc/presentation/widget/loading.dart';
import 'package:share_plus/share_plus.dart';
import 'package:icoc/presentation/widget/keep_screen_awake.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/presentation/widget/font_size_adjust_bottom_sheet.dart';
import 'package:icoc/presentation/screen/songs/widget/song_version_tab.dart';

class OneSongScreen extends StatefulWidget {
  const OneSongScreen(
      {super.key, required this.songId, required this.primaryLang});
  final String songId;
  final String primaryLang;

  @override
  State<OneSongScreen> createState() => _OneSongScreenState();
}

class _OneSongScreenState extends State<OneSongScreen>
    with TickerProviderStateMixin, KeepScreenAwake {
  TabController? tabController;
  bool _changingFavorite = false;

  @override
  void initState() {
    super.initState();
    _requestFavorite();
  }

  void _requestFavorite() {
    final id = int.tryParse(widget.songId);
    if (id != null) {
      getIt<FavoriteSongStatusBloc>()
          .add(FavoriteSongStatusEvent.statusRequested(id: id));
    }
  }

  @override
  void didUpdateWidget(OneSongScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.songId != oldWidget.songId ||
        widget.primaryLang != oldWidget.primaryLang) {
      tabController?.dispose();
      tabController = null;
      _changingFavorite = false;
      _requestFavorite();
    }
  }

  @override
  void dispose() {
    tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<SongsBloc>();
    final id = int.tryParse(widget.songId);
    final visible = bloc.allSongs.where((s) => s.id == id).firstOrNull;
    final raw = bloc.rawSongs.where((s) => s.id == id).firstOrNull;
    final versions = List<SongVersion>.of(visible?.songVersions ?? const []);

    // A shared song may be outside the current language filter. Resolve the
    // requested translation locally, without reloading or changing preferences.
    if (!versions.any((v) => v.lang.name == widget.primaryLang) &&
        raw != null) {
      versions.addAll(
          raw.songVersions.where((v) => v.lang.name == widget.primaryLang));
    }
    if (versions.isEmpty && raw != null) {
      versions.addAll(raw.songVersions);
    }
    if (id == null || versions.isEmpty) {
      final loading = id != null &&
          (bloc.state is SongsInitial || bloc.state is SongsLoadingState);
      return Scaffold(
        appBar: AppBar(),
        body: loading
            ? const Loading()
            : bloc.state.maybeWhen(
                error: (message) => ErrorTextOnScreen(
                    message: message,
                    retry: () => bloc.add(const SongsEvent.songsRequested())),
                orElse: () => const ErrorTextOnScreen()),
      );
    }
    final extraChords = !versions.any((v) => v.isChords)
        ? raw?.songVersions.where((v) => v.isChords).firstOrNull
        : null;
    if (extraChords != null) versions.add(extraChords);
    _ensureTabController(
      tabsCount: versions.length,
      initialIndex:
          versions.indexWhere((v) => v.lang.name == widget.primaryLang),
    );
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: _buildAppBar(context, id, versions, extraChords),
        body: TabBarView(
          controller: tabController,
          children: [
            for (final version in versions)
              if (identical(version, extraChords))
                ChordsTab(chords: version)
              else
                SongVersionTab(
                  key: PageStorageKey<String>(
                      'song-version-$id-${version.id}-${version.lang.name}'),
                  songVersion: version,
                ),
          ],
        ),
      ),
    );
  }

  void _ensureTabController({
    required int tabsCount,
    required int initialIndex,
  }) {
    final int boundedIndex = initialIndex.clamp(0, tabsCount - 1);
    final TabController? currentController = tabController;
    final bool shouldRecreate =
        currentController == null || currentController.length != tabsCount;

    if (!shouldRecreate) {
      return;
    }

    currentController?.dispose();
    tabController = TabController(
      length: tabsCount,
      vsync: this,
      initialIndex: boundedIndex,
    );
  }

  AppBar _buildAppBar(BuildContext context, int songId,
      List<SongVersion> versions, SongVersion? extraChords) {
    final fontSizeAdjust = FontSizeAdjustBottomSheet(context: context);

    return AppBar(
      bottom: TabBar(isScrollable: true, controller: tabController, tabs: [
        for (final version in versions)
          Tab(
              text: identical(version, extraChords)
                  ? 'chords'.tr()
                  : _languageTabText(version)),
      ]),
      elevation: 0,
      actions: [
        BlocConsumer<FavoriteSongStatusBloc, FavoriteSongStatusState>(
          listener: (context, state) {
            if (!_changingFavorite || state is FavoriteSongStatusLoadingState)
              return;
            _changingFavorite = false;
            if (state is GetFavoriteSongStatusSuccessState) {
              getIt<FavoriteSongsListBloc>()
                  .add(const FavoriteSongsEvent.getRequested());
            } else if (state is FavoriteSongStatusErrorState) {
              AppToast.show(context,
                  title: 'Favorites'.tr(), body: state.message);
              _requestFavorite();
            }
          },
          builder: (context, state) {
            return state.maybeWhen(
              success: (isFavorite) => IconButton(
                tooltip: isFavorite
                    ? 'delete from favorites'.tr()
                    : 'to favorite'.tr(),
                color:
                    isFavorite ? Theme.of(context).colorScheme.primary : null,
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                ),
                onPressed: () {
                  _changingFavorite = true;
                  getIt<FavoriteSongStatusBloc>().add(
                      FavoriteSongStatusEvent.setStatusRequested(
                          id: songId, isFavorite: !isFavorite));
                },
              ),
              orElse: () => const Icon(Icons.favorite_border),
            );
          },
        ),
        IconButton(
          tooltip: 'Share'.tr(),
          icon: const Icon(
            Icons.share,
          ),
          onPressed: () {
            shareSong(versions[tabController!.index]);
          },
        ),
        IconButton(
            tooltip: 'Font size'.tr(),
            icon: const Icon(
              Icons.text_fields_outlined,
            ),
            onPressed: () => fontSizeAdjust.bottomSheet()),
      ],
    );
  }

  String _languageTabText(SongVersion songVersion) {
    final String languageLabel =
        LanguageDisplayHelper.translatedShortLabel(songVersion.lang.name);
    if (!songVersion.isChords) {
      return languageLabel;
    }
    return '${'chords'.tr()} $languageLabel';
  }

  void shareSong(SongVersion version) {
    String text = version.text;
    final title = version.title;
    final description = version.description ?? '';
    final primaryLang = version.lang.name;

    text = FormatTextHelper.extractFormattedText(text);

    final link =
        '$ICOC_WEB_PAGE/$SONGBOOK/$ONE_SONG_SCREEN/${widget.songId}?lang=$primaryLang';
    final hint = 'Open in ICOC app:'.tr();
    text = '$title\n$description\n\n$text\n\n$hint\n$link';

    SharePlus.instance.share(ShareParams(text: text));
  }
}
