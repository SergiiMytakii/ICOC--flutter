import 'dart:io';

import 'package:carousel_slider_plus/carousel_slider_plus.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/presentation/bloc/home_menu_cubit.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/notifications_bloc/notifications_bloc.dart';
import 'package:icoc/core/helpers/in_app_review_helper.dart';
import 'package:icoc/presentation/screen/home/widget/background.dart';
import 'package:icoc/presentation/screen/home/widget/dimmed_circle.dart';
import 'package:icoc/presentation/screen/home/widget/globe_image.dart';
import 'package:icoc/presentation/screen/home/widget/notification_icon.dart';

import 'package:icoc/presentation/widget/menu_item_card.dart';
import 'package:icoc/presentation/screen/home/my_drawer.dart';
import 'package:icoc/presentation/screen/home/widget/menu_items.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _menuAnimationController;

  List<MenuItem> items = HomeScreenMenuItems.items();
  (bool, bool) _visibility = (true, true);
  final _carousel = CarouselSliderController();
  bool _manualSelection = false;
  final selectedIndex = ValueNotifier<int>(0);
  final isDrawerOpenNotifier = ValueNotifier<bool>(false);
  final angleNotifier = ValueNotifier<double>(0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false) _manualSelection = false;
    final settings = context.watch<HomeMenuCubit>().state;
    final visibility = (settings.showComics, settings.showContacts);
    if (_visibility == visibility) return;
    _visibility = visibility;
    final route = items[selectedIndex.value].routeName;
    items = HomeScreenMenuItems.items(
      showComics: settings.showComics,
      showContacts: settings.showContacts,
    );
    final index = items.indexWhere((item) => item.routeName == route);
    selectedIndex.value = index < 0 ? 0 : index;
  }

  void toggleDrawer() async {
    if (isDrawerOpenNotifier.value) {
      await _menuAnimationController.reverse();
    }
    isDrawerOpenNotifier.value = !isDrawerOpenNotifier.value;
  }

  @override
  void initState() {
    Future.delayed(Duration.zero).then((value) {
      rateApp(context);
      getIt<NotificationsBloc>().add(const NotificationsEvent.listRequested());
    });

    _menuAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    super.initState();
  }

  @override
  void dispose() {
    _menuAnimationController.dispose();
    selectedIndex.dispose();
    angleNotifier.dispose();
    isDrawerOpenNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: SafeArea(
        top: false,
        bottom: Platform.isAndroid == true,
        child: Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) => buildBody(constraints.biggest),
          ),
        ),
      ),
    );
  }

  Widget buildBody(Size screenSize) {
    final diameter = screenSize.height * 0.78;

    return Stack(
      children: [
        const BackgroundHomeScreen(),
        Positioned(
          top: MediaQuery.paddingOf(context).top,
          left: screenSize.width * 0.06 - 8,
          child: _buildMenuButton(screenSize),
        ),
        Positioned(
          left: screenSize.width * 0.1,
          top: (screenSize.height - diameter) / 2,
          width: diameter,
          height: diameter,
          child: GlobeImage(angleNotifier: angleNotifier),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: screenSize.height * 0.19,
          child: _buildCarousel(screenSize),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: isDrawerOpenNotifier,
          builder: (context, isDrawerOpen, _) =>
              isDrawerOpen ? _buildMenu() : const SizedBox(),
        ),
        Positioned(bottom: 16, left: 16, child: NotificationIcon()),
      ],
    );
  }

  Stack _buildMenu() {
    return Stack(
      children: [
        const DimmedBackground(),
        MyDrawer(_menuAnimationController, isDrawerOpenNotifier),
      ],
    );
  }

  Widget _buildMenuButton(Size screenSize) {
    final textTheme = Theme.of(context).textTheme;
    final style =
        screenSize.width > 400 ? textTheme.titleLarge : textTheme.titleMedium;
    return ValueListenableBuilder<bool>(
      valueListenable: isDrawerOpenNotifier,
      builder: (context, isOpen, _) => isOpen
          ? const SizedBox.shrink()
          : TextButton(
              onPressed: toggleDrawer,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: style?.copyWith(fontWeight: FontWeight.bold),
              ),
              child: Text('Menu'.tr(context: context)),
            ),
    );
  }

  Widget _buildCarousel(Size screenSize) {
    return Listener(
      onPointerDown: (_) {
        _manualSelection = true;
        _carousel.stopAutoPlay();
      },
      child: CarouselSlider(
        controller: _carousel,
        key: ValueKey(_visibility),
        options: CarouselOptions(
          initialPage: selectedIndex.value,
          height: screenSize.height * 0.62,
          enlargeFactor: 0.52,
          autoPlay: !_manualSelection,
          pauseAutoPlayOnTouch: false,
          enlargeCenterPage: true,
          autoPlayInterval: const Duration(seconds: 8),
          viewportFraction: 0.33,
          enlargeStrategy: CenterPageEnlargeStrategy.zoom,
          autoPlayAnimationDuration: const Duration(milliseconds: 2000),
          scrollDirection: Axis.vertical,
          onPageChanged: (index, reason) {
            selectedIndex.value = index;
            HapticFeedback.mediumImpact();
          },
          onScrolled: (scrollPosition) {
            angleNotifier.value = scrollPosition! - 10000;
          },
        ),
        items: [
          for (final (index, item) in items.indexed)
            ValueListenableBuilder<int>(
              valueListenable: selectedIndex,
              builder: (context, selected, _) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.go('/${item.routeName}'),
                child: MenuItemCard(item, selected: selected == index),
              ),
            ),
        ],
      ),
    );
  }
}
