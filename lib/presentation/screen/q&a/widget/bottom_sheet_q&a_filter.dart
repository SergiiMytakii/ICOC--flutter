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
  final bloc = getIt<QandABloc>();
  late OrderEnum _order = bloc.order;

  @override
  Widget build(BuildContext context) {
    return LanguageFilterSheet(
      languages: handler.languages,
      onlyOne: true,
      actions: Wrap(
        spacing: 8,
        alignment: WrapAlignment.center,
        children: [
          _sortButton(
              '№ 9 → 1', 'Sort articles descending'.tr(), OrderEnum.descending),
          _sortButton(
              '№ 1 → 9', 'Sort articles ascending'.tr(), OrderEnum.ascending),
          _sortButton('Shuffle'.tr(), 'Shuffle'.tr(), OrderEnum.random),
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

  Widget _sortButton(String label, String tooltip, OrderEnum order) {
    return ChoiceChip(
      label: Text(label),
      tooltip: tooltip,
      selected: _order == order,
      onSelected: (_) {
        setState(() => _order = order);
        bloc.add(QandAEvent.requested(order: order));
      },
    );
  }
}
