import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/injection.dart';

class AnimatedFilterIconButton extends StatefulWidget {
  final VoidCallback onTap;
  final String shouldAnimate;
  final bool shouldAnimateForever;
  final String? primaryLanguage;
  final String? tooltip;

  const AnimatedFilterIconButton(
      {super.key,
      required this.onTap,
      required this.shouldAnimate,
      this.shouldAnimateForever = false,
      this.primaryLanguage,
      this.tooltip});

  @override
  State<AnimatedFilterIconButton> createState() =>
      _AnimatedFilterIconButtonState();
}

class _AnimatedFilterIconButtonState extends State<AnimatedFilterIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _initAnimation();
  }

  @override
  void didUpdateWidget(AnimatedFilterIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shouldAnimateForever != widget.shouldAnimateForever) {
      _initAnimation();
    }
  }

  void _initAnimation() {
    final shouldAnimate =
        getIt<LocalCache>().getBool(widget.shouldAnimate) ?? true;
    if (shouldAnimate || widget.shouldAnimateForever) {
      _controller.repeat(reverse: true);
    } else {
      _controller.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = ColorTween(begin: colors.primary, end: colors.onSurface);
    final tooltip = widget.tooltip ?? 'icon_button_actions_app_bar_filter'.tr();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final color = tint.evaluate(_controller);

        return Transform.scale(
          scale: 1.0 + 0.3 * _controller.value,
          child: IconButton(
            icon: Row(mainAxisSize: MainAxisSize.min, children: [
              if (widget.primaryLanguage != null)
                Text(
                  widget.primaryLanguage!,
                  style: TextStyle(
                    fontSize: 22,
                    color: color,
                  ),
                ),
              Icon(
                Icons.filter_alt_outlined,
                color: color,
              ),
            ]),
            tooltip: tooltip,
            onPressed: () {
              _controller.animateBack(0);
              getIt<LocalCache>().saveBool(widget.shouldAnimate, false);
              widget.onTap();
            },
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
