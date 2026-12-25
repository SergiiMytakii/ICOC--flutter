import 'package:flutter/material.dart';

class BackgroundHomeScreen extends StatelessWidget {
  const BackgroundHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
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
      child: Image.asset(
        'assets/images/space/space10.jpg',
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
  }
}
