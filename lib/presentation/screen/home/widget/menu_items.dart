import 'package:flutter/material.dart';
import 'package:icoc/core/routes/app_routes.dart';

class MenuItem {
  final String title;
  final IconData icon;
  final String routeName;

  const MenuItem(this.title, this.icon, this.routeName);
}

class HomeScreenMenuItems {
  static List<MenuItem> items() => const [
        MenuItem('drawer_song_book', Icons.music_note_outlined, SONGBOOK),
        MenuItem('Insights', Icons.lightbulb_outline, INSIGHTS),
        MenuItem('drawer_first_principles', Icons.book_outlined, BIBLE_STUDY),
        MenuItem(
            'drawer_q_and_a', Icons.question_answer_outlined, Q_AND_ANSVERS),
        MenuItem('Video', Icons.play_arrow_rounded, VIDEO),
        MenuItem('Comics', Icons.auto_stories_outlined, COMICS),
        MenuItem(
            'Church contacts', Icons.location_on_outlined, CHURCH_CONTACTS),
        MenuItem('Feedbacks', Icons.thumb_up_alt_outlined, FEEDBACK_SCREEN),
      ];
}
