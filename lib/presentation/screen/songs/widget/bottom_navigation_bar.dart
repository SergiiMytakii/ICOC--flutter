import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:icoc/presentation/screen/songs/favorites_screen.dart';
import 'package:icoc/presentation/screen/songs/song_book_screen.dart';

class MyBottomNavigationBar extends StatefulWidget {
  const MyBottomNavigationBar({super.key});

  @override
  State<MyBottomNavigationBar> createState() => _MyBottomNavigationBarState();
}

class _MyBottomNavigationBarState extends State<MyBottomNavigationBar> {
  int _selectedPageIndex = 0;

  void _selectPage(int index) {
    setState(() {
      _selectedPageIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedPageIndex,
        children: [
          const SongBookScreen(),
          const FavoritesScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
            border:
                Border(top: BorderSide(color: Theme.of(context).dividerColor))),
        child: BottomNavigationBar(
          useLegacyColorScheme: false,
          currentIndex: _selectedPageIndex,
          onTap: _selectPage,
          items: [
            BottomNavigationBarItem(
              label: 'bottom_navigation_bar_list'.tr(),
              icon: const Icon(Icons.queue_music),
            ),
            BottomNavigationBarItem(
              label: 'bottom_navigation_bar_favorites'.tr(),
              icon: const Icon(Icons.favorite_border),
              activeIcon: const Icon(Icons.favorite),
            ),
          ],
        ),
      ),
    );
  }
}
