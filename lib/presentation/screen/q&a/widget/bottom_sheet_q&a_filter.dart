import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/q&a_bloc/list_q&a/q&a_bloc.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';

class BottomSheetQandAFilter extends StatefulWidget {
  const BottomSheetQandAFilter({super.key});

  @override
  State<BottomSheetQandAFilter> createState() => _BottomSheetQandAFilterState();
}

class _BottomSheetQandAFilterState extends State<BottomSheetQandAFilter> {
  final handler = getIt<QandAUserLanguagesHandler>();

  @override
  Widget build(BuildContext context) {
    return LanguageFilterSheet(
      languages: handler.languages,
      onlyOne: true,
      actions: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _sortButton(Icons.arrow_downward, 'Sort articles descending'.tr(),
              OrderEnum.descending),
          _sortButton(Icons.arrow_upward, 'Sort articles ascending'.tr(),
              OrderEnum.ascending),
          _sortButton(Icons.shuffle, 'Shuffle'.tr(), OrderEnum.random),
        ],
      ),
      onChanged: (languages) async {
        await handler.saveAllLanguages(languages);
        unawaited(getIt<PushNotificationService>()
            .syncTopicLangSubscriptionsFor('qanda', languages));
        getIt<QandABloc>().add(const QandAEvent.requested());
        if (mounted) setState(() {});
      },
    );
  }

  Widget _sortButton(IconData icon, String tooltip, OrderEnum order) {
    final bloc = getIt<QandABloc>();
    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      color: Theme.of(context).colorScheme.primary,
      onPressed: bloc.state == const QandAState.empty()
          ? null
          : () => bloc.add(QandAEvent.requested(order: order)),
    );
  }
}
