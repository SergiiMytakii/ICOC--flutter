import 'package:flutter/material.dart';

class DimmedBackground extends StatelessWidget {
  const DimmedBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(child: ColoredBox(color: Color(0xE6091025)));
  }
}
