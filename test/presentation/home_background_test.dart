import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/presentation/screen/home/widget/background.dart';

void main() {
  testWidgets('The same still sky appears each time home opens',
      (tester) async {
    for (var visit = 0; visit < 2; visit++) {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: BackgroundHomeScreen(),
        ),
      );
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 2),
      );
      expect(find.image(const AssetImage('assets/images/space/space10.jpg')),
          findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
