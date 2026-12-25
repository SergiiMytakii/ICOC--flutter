import 'dart:math';

import 'package:flutter/material.dart';
import 'package:icoc/presentation/screen/home/widget/comet.dart';

class BackgroundHomeScreen extends StatefulWidget {
  BackgroundHomeScreen({super.key});

  @override
  State<BackgroundHomeScreen> createState() => _BackgroundHomeScreenState();
}

class _BackgroundHomeScreenState extends State<BackgroundHomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotationAnimation;
  late final int backgroundIndex;
  final launchComet = ValueNotifier<int>(0);
  int? cometIndex;
  final List<CometAnimation> launchedComets = [];
  final Random random = Random();

  @override
  void initState() {
    backgroundIndex = random.nextInt(10) + 1;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2000),
    )..repeat();

    _rotationAnimation = Tween<double>(
      //initialy rotate background image every launch randomely
      begin: pi / 2 * random.nextInt(5),
      end: -pi * 2,
    ).animate(_controller);

    DateTime lastCometLaunchTime = DateTime.now().subtract(
      const Duration(seconds: 3),
    );
    _controller.addListener(() {
      // randonly launch comets
      final i = (_controller.value * 1000).toInt() % 3;
      if (i == 0) {
        final now = DateTime.now();
        if (now.difference(lastCometLaunchTime).inSeconds >= 3) {
          launchComet.value = random.nextInt(4);
          lastCometLaunchTime = now;
        }
      }
    });

    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  final List<CometAnimation> comets = [
    const CometAnimation(
      startOffset: Offset(-1, 0.3),
      endOffset: Offset(2, 0.1),
      rotationAngle: pi / 60,
      topOffset: 0.5,
    ),
    const CometAnimation(
      startOffset: Offset(-1, 0.6),
      endOffset: Offset(2, -0.5),
      rotationAngle: -pi / 20,
      topOffset: 1.3,
    ),
    const CometAnimation(
      startOffset: Offset(-1, 0.2),
      endOffset: Offset(2, 8),
      rotationAngle: pi / 50,
      topOffset: 0.3,
      initialRotation: pi,
    ),
    const CometAnimation(
      startOffset: Offset(-1, 0.5),
      endOffset: Offset(2, 6),
      rotationAngle: pi / 60,
      topOffset: 0.3,
      initialRotation: pi / 1.5,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    return Stack(
      children: [
        Transform.scale(
          scale: 2.3,
          child: RotationTransition(
            turns: _rotationAnimation,
            child: Image.asset(
              'assets/images/space/space$backgroundIndex.jpg',
              cacheWidth: screenSize.width.toInt(),
              cacheHeight: screenSize.height.toInt(),
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color(0xDA1C1D48),
                  Color(0xE0080F22),
                  Color(0xCE393268),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: launchComet,
          builder: (context, cometIndex, __) {
            launchedComets.add(
              comets[cometIndex].copyWith(
                key: ValueKey(Random().nextInt(1000000)),
              ),
            );
            if (launchedComets.length > 3) launchedComets.removeAt(0);
            return Stack(children: launchedComets);
          },
        ),
      ],
    );
  }
}
