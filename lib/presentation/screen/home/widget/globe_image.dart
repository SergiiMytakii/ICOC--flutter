import 'package:flutter/material.dart';

class GlobeImage extends StatelessWidget {
  const GlobeImage({super.key, required this.angleNotifier});

  final ValueNotifier<double> angleNotifier;

  // Map the artwork's luminance to a navy-to-ice gradient, preserving alpha.
  static const _blueGlobe = ColorFilter.matrix([
    0.12, 0.43, 0.04, 0.10, 0, // Red
    0.13, 0.44, 0.04, 0.28, 0, // Green
    0.11, 0.38, 0.04, 0.47, 0, // Blue
    0, 0, 0, 1, 0, // Alpha
  ]);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x80879CFF), blurRadius: 28),
          BoxShadow(color: Color(0xA6BCE3FF), blurRadius: 5),
        ],
      ),
      // Keep the text backdrop still as the artwork rotates underneath.
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xA6C3EEFF)),
        gradient: const RadialGradient(
          center: Alignment(-0.15, 0),
          radius: 0.56,
          colors: [Color(0xB0061A33), Color(0x98061A33), Color(0x00061A33)],
          stops: [0, 0.66, 0.97],
        ),
      ),
      child: ValueListenableBuilder<double>(
        valueListenable: angleNotifier,
        child: RepaintBoundary(
          child: ColorFiltered(
            colorFilter: _blueGlobe,
            child: Image.asset(
              'assets/images/globe1.png',
              excludeFromSemantics: true,
            ),
          ),
        ),
        builder: (context, angle, child) =>
            Transform.rotate(angle: angle, child: child),
      ),
    );
  }
}
