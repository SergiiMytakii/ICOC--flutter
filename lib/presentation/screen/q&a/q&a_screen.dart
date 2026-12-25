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
import 'package:icoc/presentation/widget/no_content_warning.dart';
import 'package:icoc/presentation/widget/unfocus_keyboard.dart';

class QuestionsAndAnswers extends StatefulWidget {
  QuestionsAndAnswers({super.key});

  @override
  State<QuestionsAndAnswers> createState() => _QuestionsAndAnswersState();
}

class _QuestionsAndAnswersState extends State<QuestionsAndAnswers> {
  String previousQuery = '';
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(screenName: 'Q&A');
    final bloc = getIt<QandABloc>();
    bloc.state.whenOrNull(
      searchSuccess: (articles) => bloc.add(const QandAEvent.requested()),
    );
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
                    callback: (String query) {
                      if (query.length > 2) {
                        previousQuery = query;
                        getIt<QandABloc>()
                            .add(QandAEvent.requested(query: query));
                      } else if (previousQuery.length > query.length) {
                        //if user deletes a characters
                        getIt<QandABloc>().add(const QandAEvent.requested());
                      }
                    },
                  ),
                  BlocBuilder<QandABloc, QandAState>(
                    builder: (context, state) {
                      return state.when(
                          initial: () {
                            _getArticles();
                            return const SliverToBoxAdapter(
                                child: SizedBox.shrink());
                          },
                          loading: () =>
                              const SliverToBoxAdapter(child: Loading()),
                          empty: () {
                            Future.delayed(const Duration(seconds: 3))
                                .then((_) => showLangFilter(context));
                            return SliverToBoxAdapter(
                              child: SizedBox(
                                  height: MediaQuery.of(context).size.height,
                                  child: const NoContentWarning()),
                            );
                          },
                          success: (articles) => _buildArticlesList(articles),
                          searchSuccess: (articles) => articles.isEmpty
                              ? SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24, vertical: 72),
                                    child: Text(
                                        'There is nothing here yet!'.tr(),
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                  ),
                                )
                              : _buildArticlesList(articles),
                          error: (message) =>
                              _buildErrorWidget(context, message));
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

  SliverToBoxAdapter _buildErrorWidget(BuildContext context, String message) {
    return SliverToBoxAdapter(
      child: RefreshIndicator.adaptive(
        onRefresh: () => _getArticles(),
        child: SizedBox(
            height: MediaQuery.of(context).size.height,
            child: ListView(
              children: [
                ErrorTextOnScreen(message: message),
              ],
            )),
      ),
    );
  }

  Future<void> _getArticles() async {
    getIt<QandABloc>().add(const QandAEvent.requested());
  }
}
