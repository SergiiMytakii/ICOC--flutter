import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/presentation/bloc/q&a_bloc/list_q&a/q&a_bloc.dart';
import 'package:flutter/material.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/screen/q&a/widget/bottom_sheet_q&a_filter.dart';
import 'package:icoc/presentation/widget/animated_filter_button.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';
import 'package:icoc/presentation/widget/section_title.dart';

class QandAAppbar extends StatefulWidget {
  final TextEditingController controller;
  QandAAppbar({
    super.key,
    required this.title,
    required this.callback,
    required this.controller,
  });
  final String title;
  final ValueChanged<String> callback;

  @override
  State<QandAAppbar> createState() => _QandAAppbarState();
}

class _QandAAppbarState extends State<QandAAppbar> {
  final GlobalKey<TooltipState> tooltipKey7 = GlobalKey<TooltipState>();

  bool _tooltipVisible = true;

  @override
  void initState() {
    showTooltip();
    super.initState();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    context.watch<QandABloc>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final searchHeight = MediaQuery.textScalerOf(context).scale(16) * 1.5 + 20;
    return SliverAppBar(
      title: SectionTitle(widget.title),
      centerTitle: true,
      pinned: true,
      actions: [_buildFilterIcon(context)],
      expandedHeight: kToolbarHeight + searchHeight + 8,
      floating: true,
      stretch: true,
      flexibleSpace: FlexibleSpaceBar(
        background: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            height: searchHeight + 8,
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: CupertinoSearchTextField(
              controller: widget.controller,
              onChanged: widget.callback,
              style: theme.textTheme.bodyLarge,
              placeholderStyle: theme.textTheme.bodyLarge!
                  .copyWith(color: colors.onSurfaceVariant),
              cursorColor: colors.primary,
              itemColor: colors.onSurfaceVariant,
              prefixInsets: const EdgeInsetsDirectional.only(start: 12, end: 4),
              suffixInsets: const EdgeInsetsDirectional.only(end: 12),
              borderRadius: BorderRadius.circular(12),
              backgroundColor: colors.surfaceContainerHighest,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterIcon(BuildContext context) {
    return Stack(
      children: [
        Visibility(
          visible: _tooltipVisible,
          child: Tooltip(
            message: 'Filter languages'.tr(),
            key: tooltipKey7,
            preferBelow: true,
            triggerMode: TooltipTriggerMode.manual,
            child: Container(
              height: 40,
              width: 30,
            ),
          ),
        ),
        AnimatedFilterIconButton(
          tooltip: 'Filter languages'.tr(),
          shouldAnimate: 'shouldQuestionsFilterAnimate',
          shouldAnimateForever:
              getIt<QandAUserLanguagesHandler>().getActiveLanguages().isEmpty,
          languageCount:
              getIt<QandAUserLanguagesHandler>().getActiveLanguages().length,
          primaryLanguage: getIt<QandAUserLanguagesHandler>()
              .getActiveLanguages()
              .firstOrNull,
          onTap: () => showLangFilter(context),
        ),
      ],
    );
  }

  void showTooltip() async {
    final double tooltipShown =
        await getIt<LocalCache>().getDouble(StorageKeys.shouldShowTooltip) ??
            0.0;
    if (tooltipShown < 5.0) {
      Future.delayed(const Duration(milliseconds: 1500)).then((value) {
        tooltipKey7.currentState?.ensureTooltipVisible();
        Future.delayed(const Duration(seconds: 6), () {
          if (mounted) {
            setState(() {
              _tooltipVisible = false;
            });
          }
        });
      });
      getIt<LocalCache>()
          .saveDouble(StorageKeys.shouldShowTooltip, tooltipShown + 1);
    }
  }
}

Future<void> showLangFilter(BuildContext context) =>
    showLanguageFilter(context, const BottomSheetQandAFilter());
