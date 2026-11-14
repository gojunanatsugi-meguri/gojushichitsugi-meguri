// 船が流れる動きと、使用済みの判子の動きのテスト

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gojushichitsugi_meguri/widgets/river_boat.dart';
import 'package:gojushichitsugi_meguri/widgets/used_hanko.dart';

// 船の絵の左端の位置
double boatLeft(WidgetTester tester) =>
    tester.getTopLeft(find.descendant(of: find.byType(RiverBoat), matching: find.byType(Image))).dx;

Widget wrap(Widget child, {bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(size: const Size(400, 800), disableAnimations: reduceMotion),
    child: Scaffold(
      body: Center(child: SizedBox(width: 360, child: child)),
    ),
  ),
);

void main() {
  testWidgets('船は時間がたつと右へ進む', (tester) async {
    await tester.pumpWidget(wrap(const RiverBoat()));
    final first = boatLeft(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(boatLeft(tester), greaterThan(first));
    // ずっと動き続けるので、最後に画面から外して止める
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('「動きを減らす」の設定では、船は止まったまま', (tester) async {
    await tester.pumpWidget(wrap(const RiverBoat(), reduceMotion: true));
    final first = boatLeft(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(boatLeft(tester), first);
    expect(tester.hasRunningAnimations, false);
  });

  testWidgets('使った直後の判子は、大きい状態から押されて元の大きさになる', (tester) async {
    await tester.pumpWidget(wrap(const UsedHanko(size: 100, animate: true)));
    await tester.pump(); // 押す動きは、最初の画面が出たあとに始まる
    await tester.pump(const Duration(milliseconds: 100));
    final pressing = tester.widget<Transform>(
      find.descendant(of: find.byType(UsedHanko), matching: find.byType(Transform)).first,
    );
    expect(pressing.transform.getMaxScaleOnAxis(), greaterThan(1.2));

    await tester.pumpAndSettle();
    final pressed = tester.widget<Transform>(
      find.descendant(of: find.byType(UsedHanko), matching: find.byType(Transform)).first,
    );
    expect(pressed.transform.getMaxScaleOnAxis(), closeTo(1.0, 0.001));
    expect(find.text('使用済'), findsOneWidget);
  });

  testWidgets('前に使ったクーポンの判子は、動かずに押した状態で出る', (tester) async {
    await tester.pumpWidget(wrap(const UsedHanko(size: 100)));
    expect(tester.hasRunningAnimations, false);
    expect(find.text('使用済'), findsOneWidget);
  });
}
