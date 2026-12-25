import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/domain/model/q&a/q&a_model.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/q&a_bloc/list_q&a/q&a_bloc.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/screen/q&a/widget/q_and_a_app_bar.dart';
import 'package:icoc/presentation/widget/section_list_tile.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/presentation/widget/loading.dart';
import 'package:icoc/presentation/widget/content_notice.dart';
import 'package:icoc/presentation/widget/unfocus_keyboard.dart';

class QuestionsAndAnswers extends StatefulWidget {
  QuestionsAndAnswers({super.key});

  @override
  State<QuestionsAndAnswers> createState() => _QuestionsAndAnswersState();
}

class _QuestionsAndAnswersState extends State<QuestionsAndAnswers> {
  final _search = TextEditingController();
  String get query => _search.text.trim();
  bool get _shortQuery => query.isNotEmpty && query.characters.length < 3;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() {
    _search.clear();
    _getArticles();
  }

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(screenName: 'Q&A');
    final bloc = getIt<QandABloc>();
    if (bloc.searching) bloc.add(const QandAEvent.requested(query: ''));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: UnfocusOnTapOutside(
        child: RefreshIndicator.adaptive(
          edgeOffset: 130,
          onRefresh: () => _getArticles(),
          child: SafeArea(
              top: false,
              child: CustomScrollView(
                cacheExtent: 0,
                physics: const BouncingScrollPhysics(),
                slivers: <Widget>[
                  QandAAppbar(
                    title: 'drawer_q_and_a'.tr(),
                    controller: _search,
                    callback: (_) => _getArticles(),
                  ),
                  BlocBuilder<QandABloc, QandAState>(
                    builder: (context, state) {
                      if (_shortQuery) {
                        return SliverToBoxAdapter(
                            child: SearchHint(
                                message: 'short_question_search'.tr(),
                                onReset: _reset));
                      }
                      return state.when(
                          initial: () {
                            getIt<QandABloc>()
                                .add(const QandAEvent.requested());
                            return const SliverToBoxAdapter(
                                child: SizedBox.shrink());
                          },
                          loading: () =>
                              const SliverToBoxAdapter(child: Loading()),
                          empty: () => SliverFillRemaining(
                              child: ContentNotice.languages(
                                  () => showLangFilter(context))),
                          success: (articles) => _buildArticlesList(articles),
                          searchSuccess: (articles) => articles.isEmpty
                              ? SliverFillRemaining(
                                  child: ContentNotice.search(query, _reset))
                              : _buildArticlesList(articles),
                          error: (message) => SliverFillRemaining(
                              child: ErrorTextOnScreen(
                                  message: message, retry: _getArticles)));
                    },
                  ),
                ],
              )),
        ),
      ),
    );
  }

  SliverList _buildArticlesList(List<QandAModel> articles) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final article = articles[index];
          return SectionListTile(
            title: article.title,
            number: article.id,
            onTap: () => context.go(
              '/$Q_AND_ANSVERS/$ONE_Q_AND_A_SCREEN',
              extra: article,
            ),
          );
        },
        childCount: articles.length,
      ),
    );
  }

  Future<void> _getArticles() async {
    if (mounted) setState(() {});
    if (!_shortQuery)
      getIt<QandABloc>().add(QandAEvent.requested(query: query));
  }
}
