import 'package:flutter/material.dart';

class GlobeImage extends StatelessWidget {
  const GlobeImage({super.key, required this.angleNotifier});

  final ValueNotifier<double> angleNotifier;

  // Screen the grayscale artwork over the ocean by using luminance as
  // the opacity of white. This keeps the ocean stationary during rotation.
  static const _artwork = ColorFilter.matrix([
    0, 0, 0, 1, 0, // Red
    0, 0, 0, 1, 0, // Green
    0, 0, 0, 1, 0, // Blue
    0.2126 * 0.63, 0.7152 * 0.63, 0.0722 * 0.63, 0, 0, // Alpha
  ]);
  static const _shade = Color.fromRGBO(4, 14, 35, 0.63);

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-0.4, 0.08),
          radius: 0.884,
          colors: [Color(0xFF142847), Color(0xFF243F64)],
        ),
        boxShadow: [
          BoxShadow(color: Color(0x327075DC), blurRadius: 70),
          BoxShadow(
              color: Color(0x42809CFF), blurRadius: 32, offset: Offset(-4, 0)),
          BoxShadow(
              color: Color(0x85A5CDFF), blurRadius: 4, offset: Offset(-2, 0)),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x80CFEDFF)),
        gradient: const RadialGradient(
          colors: [Color(0x00A2CCFF), Color(0x0CA2CCFF), Color(0x54A2CCFF)],
          stops: [0.92, 0.96, 1],
        ),
      ),
      // Keep the text backdrop still as the artwork rotates underneath.
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.1, 0),
            radius: 0.75,
            transform: _MenuShadeTransform(),
            colors: [_shade, Color(0x00040E23)],
            stops: [0.54, 1],
          ),
        ),
        child: ValueListenableBuilder<double>(
          valueListenable: angleNotifier,
          child: RepaintBoundary(
            child: ColorFiltered(
              colorFilter: _artwork,
              child: Image.asset(
                'assets/images/globe1.png',
                excludeFromSemantics: true,
              ),
            ),
          ),
          builder: (context, angle, child) =>
              Transform.rotate(angle: angle, child: child),
        ),
      ),
    );
  }
}

// Compress the shade vertically so the poles stay bright behind the menu.
class _MenuShadeTransform extends GradientTransform {
  const _MenuShadeTransform();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    const scaleY = 0.46 / 0.75;
    return Matrix4.diagonal3Values(1, scaleY, 1)
      ..setTranslationRaw(0, bounds.center.dy * (1 - scaleY), 0);
  }
}
