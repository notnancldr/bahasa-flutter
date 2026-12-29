import 'package:bahasa/core/widgets/streak_fire.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'streak fire updates without motion when animations are reduced',
    (tester) async {
      Widget fire(DateTime? date) => MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: StreakFire(activeDate: date)),
        ),
      );

      StreakFirePainter painter() {
        final paint = tester.widget<CustomPaint>(
          find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint && widget.painter is StreakFirePainter,
          ),
        );
        return paint.painter! as StreakFirePainter;
      }

      await tester.pumpWidget(fire(DateTime.now()));
      expect(painter().active, isTrue);
      expect(painter().sparks, isFalse);

      await tester.pumpWidget(fire(null));
      expect(painter().active, isFalse);
      expect(painter().sparks, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
