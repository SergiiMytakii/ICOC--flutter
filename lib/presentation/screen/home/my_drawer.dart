import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:icoc/core/constants.dart';
import 'package:icoc/core/routes/app_routes.dart';

class AnimatedDrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String route;
  final Animation<Offset> animation;

  AnimatedDrawerItem(
      {super.key,
      required this.icon,
      required this.title,
      required this.route,
      required this.animation});

  @override
  Widget build(BuildContext context) {
    final color = route == CHURCH_CONTACTS
        ? ScreenColors.churchContactsOnDark
        : Colors.white;
    return SlideTransition(
      position: animation,
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium!
              .copyWith(color: color, fontWeight: FontWeight.bold),
        ),
        onTap: () => context.go(
          '/$route',
        ),
      ),
    );
  }
}

class MyDrawer extends StatefulWidget {
  final ValueNotifier<bool> isDrawerOpenNotifier;
  MyDrawer(this.animationController, this.isDrawerOpenNotifier, {super.key});
  final AnimationController animationController;
  @override
  State<MyDrawer> createState() => _MyDrawerState();
}

class _MyDrawerState extends State<MyDrawer> {
  static const _items = [
    (icon: Icons.location_on, title: 'Church contacts', route: CHURCH_CONTACTS),
    (icon: Icons.info, title: 'Terms of Use', route: TERMS_OF_USE),
    (icon: Icons.share, title: 'drawer_share_app', route: SHARE_APP_SCREEN),
    (icon: Icons.info, title: 'drawer_about_app', route: ABOUT_APP_SCREEN),
    (icon: Icons.settings, title: 'drawer_settings', route: SETTINGS),
  ];

  late final List<Animation<Offset>> itemAnimations;

  @override
  void initState() {
    super.initState();
    itemAnimations = List.generate(
      _items.length,
      (index) => Tween<Offset>(
        begin: const Offset(-1, 0),
        end: const Offset(0, 0),
      ).animate(
        CurvedAnimation(
          parent: widget.animationController,
          curve: Interval(
            index / _items.length,
            (index + 1) / _items.length,
            curve: Curves.easeInOut,
          ),
        ),
      ),
    );

    widget.animationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 60),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconButton(
          icon: const Icon(Icons.close, size: 30),
          color: Colors.white,
          onPressed: () => widget.animationController.reverse().then((value) {
            widget.isDrawerOpenNotifier.value = false;
          }),
        ),
        ...List.generate(_items.length, (index) {
          final item = _items[index];
          return AnimatedDrawerItem(
              icon: item.icon,
              title: item.title.tr(context: context),
              route: item.route,
              animation: itemAnimations[index]);
        }),
      ]),
    );
  }
}
