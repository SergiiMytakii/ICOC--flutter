import 'package:auto_size_text/auto_size_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_state.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/presentation/screen/home/widget/menu_items.dart';
import 'package:icoc/theme.dart';

class MenuItemCard extends StatelessWidget {
  const MenuItemCard(this.item, {required this.selected, super.key});

  final MenuItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final color = selected ? Colors.white : const Color(0xCCFFFFFF);
    return Semantics(
      selected: selected,
      child: Padding(
        padding: EdgeInsets.only(left: width * 0.13, right: width * 0.04),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 46,
              decoration: BoxDecoration(
                color: selected
                    ? myDarkTheme.colorScheme.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            _MenuItemIcon(item: item, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: AutoSizeText(
                item.title.tr(context: context),
                maxLines: 3,
                wrapWords: false,
                style: TextStyle(
                  fontSize: 30,
                  height: 1.16,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItemIcon extends StatelessWidget {
  const _MenuItemIcon({required this.item, required this.color});

  final MenuItem item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(item.icon, size: 40, color: color);

    Widget withBadge(BuildContext context, int unreadCount) {
      return Badge(
        isLabelVisible: unreadCount > 0,
        backgroundColor: const Color(0xFFCF374F),
        textColor: Colors.white,
        label: Text(unreadCount > 9 ? '9+' : '$unreadCount'),
        child: icon,
      );
    }

    if (item.routeName == SONGBOOK) {
      return BlocSelector<SongsBloc, SongsState, int>(
        selector: (SongsState state) => state.maybeWhen(
          success: (songs, unreadCount, newSongIds) => unreadCount,
          orElse: () => 0,
        ),
        builder: withBadge,
      );
    }

    if (item.routeName == BIBLE_STUDY) {
      return BlocSelector<BibleStudyBloc, BibleStudyState, int>(
        selector: (BibleStudyState state) => state.maybeWhen(
          success: (topics, unreadCount, newTopicIds, newLessonIds) =>
              unreadCount,
          orElse: () => 0,
        ),
        builder: withBadge,
      );
    }

    if (item.routeName != INSIGHTS) {
      return icon;
    }

    return BlocSelector<InsightsBloc, InsightsState, int>(
      selector: (InsightsState state) => state.maybeWhen(
        loaded: (
          List<dynamic> _,
          List<String> __,
          Map<String, bool> ___,
          Set<String> ____,
          Set<String> _____,
          int unreadCount,
          String? ______,
        ) =>
            unreadCount,
        orElse: () => 0,
      ),
      builder: withBadge,
    );
  }
}
