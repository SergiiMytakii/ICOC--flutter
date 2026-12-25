import 'package:flutter/material.dart';
import 'package:icoc/core/routes/app_routes.dart';

class MenuItem {
  final String title;
  final IconData icon;
  final String routeName;

  const MenuItem(this.title, this.icon, this.routeName);
}

class HomeScreenMenuItems {
  static List<MenuItem> items(
          {bool showComics = true, bool showContacts = true}) =>
      [
        const MenuItem('drawer_song_book', Icons.music_note_outlined, SONGBOOK),
        const MenuItem('Insights', Icons.lightbulb_outline, INSIGHTS),
        const MenuItem(
            'drawer_first_principles', Icons.book_outlined, BIBLE_STUDY),
        const MenuItem(
            'drawer_q_and_a', Icons.question_answer_outlined, Q_AND_ANSVERS),
        const MenuItem('Video', Icons.play_arrow_rounded, VIDEO),
        if (showComics)
          const MenuItem('Comics', Icons.auto_stories_outlined, COMICS),
        if (showContacts)
          const MenuItem(
              'Church contacts', Icons.location_on_outlined, CHURCH_CONTACTS),
        const MenuItem(
            'Feedbacks', Icons.thumb_up_alt_outlined, FEEDBACK_SCREEN),
      ];
}
