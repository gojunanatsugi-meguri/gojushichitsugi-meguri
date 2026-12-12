// 船が流れる動きと、使用済みの判子の動きのテスト

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gojushichitsugi_meguri/widgets/river_boat.dart';
import 'package:gojushichitsugi_meguri/widgets/used_hanko.dart';

// 船頭の絵の濃さ。pose1 は棹を後ろまで押した絵、pose2 は棹を前に突いた絵
double poseOpacity(WidgetTester tester, String key) => tester.widget<Opacity>(find.byKey(ValueKey(key))).opacity;

// 船の絵の上端の位置（波に合わせて上下に揺れる）
double boatTop(WidgetTester tester) => tester.getTopLeft(find.byKey(const ValueKey('pose1'))).dy;

Widget wrap(Widget child, {bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(size: const Size(400, 800), disableAnimations: reduceMotion),
    child: Scaffold(
      body: Center(child: SizedBox(width: 360, child: child)),
    ),
  ),
);

void main() {
  testWidgets('船頭は棹を前に突いた絵と、後ろまで押した絵を交互に見せる。船は上下に揺れる', (tester) async {
    await tester.pumpWidget(wrap(const RiverBoat()));
    await tester.pump(const Duration(milliseconds: 300));
    // 最初は、棹を前に突いた絵
    expect(poseOpacity(tester, 'pose2'), 1);
    expect(poseOpacity(tester, 'pose1'), 0);
    final top = boatTop(tester);

    // 棹をさす動き（2.4秒）の後半は、後ろまで押した絵
    await tester.pump(const Duration(milliseconds: 1200));
    expect(poseOpacity(tester, 'pose1'), 1);
    expect(poseOpacity(tester, 'pose2'), 0);
    expect(boatTop(tester), isNot(top));

    // ずっと動き続けるので、最後に画面から外して止める
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('「動きを減らす」の設定では、船頭も船も止まったまま', (tester) async {
    await tester.pumpWidget(wrap(const RiverBoat(), reduceMotion: true));
    final top = boatTop(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(boatTop(tester), top);
    expect(poseOpacity(tester, 'pose1'), 1);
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
    expect(find.bySemanticsLabel('使用済'), findsOneWidget);
  });

  testWidgets('前に使ったクーポンの判子は、動かずに押した状態で出る', (tester) async {
    await tester.pumpWidget(wrap(const UsedHanko(size: 100)));
    expect(tester.hasRunningAnimations, false);
    expect(find.bySemanticsLabel('使用済'), findsOneWidget);
  });
}
