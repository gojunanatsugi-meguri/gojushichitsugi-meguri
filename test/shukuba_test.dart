import 'package:flutter/foundation.dart';
// 宿場印のテスト。全部の地点のスタンプがそろったときに手に入り、説明の画面が開くことを確かめる

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:gojushichitsugi_meguri/main.dart';
import 'package:gojushichitsugi_meguri/models/app_state.dart';
import 'package:gojushichitsugi_meguri/screens/home_screen.dart';
import 'package:gojushichitsugi_meguri/screens/shukuba_screen.dart';

import 'quiz_flow_test.dart' show scanDemo;
import 'widget_test.dart' show startApp;

// 全部の地点のスタンプを、1日ずつずらして押した状態を作る
AppState allStampedState() {
  final s = AppState();
  for (final (i, shop) in shops.indexed) {
    s.checkIn(shop, now: DateTime(2027, 1, 20 + i, 10));
  }
  return s;
}

// 端末の「動きを減らす」をオンにする。
// 船の絵はずっと動き続けるので、オンにしないと pumpAndSettle（動きが止まるまで待つ）が終わらない
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  test('AndroidとWebでは問屋が藍色、本陣が朱色になる', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = platform;
      final useFiveColors = kIsWeb || platform == TargetPlatform.android;
      expect(ranks.map((rank) => rank.color), [
        const Color(0xFFB08D57),
        const Color(0xFF8C8C8C),
        useFiveColors ? const Color(0xFF345B83) : const Color(0xFFC9A227),
        useFiveColors ? const Color(0xFFB54735) : const Color(0xFFC9A227),
        const Color(0xFFD4AF37),
      ]);
      expect(ranks.map((rank) => rank.minKm), [0, 110, 220, 330, 440]);
    }
  });

  test('スタンプがそろっていないときは、宿場印はまだない', () {
    final s = AppState()..checkIn(findShopById('shop1')!);
    expect(s.shukubaObtainedAt, isNull);
  });

  test('全部そろうと、最後のスタンプの日時に宿場印を手に入れたことになる', () {
    final s = allStampedState();
    expect(s.allStamped, true);
    expect(s.shukubaObtainedAt, DateTime(2027, 1, 24, 10));
  });

  test('次の位は、歩いた距離から決まる。いちばん上なら null', () {
    final s = AppState();
    expect(s.nextRank?.key, 'hikyaku');
    s.addDemoDistance(550);
    expect(s.nextRank, isNull);
  });

  testWidgets('宿場印の画面に、手に入れた日・今の位・枚方宿の説明が出る', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    reduceMotion(tester);

    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: allStampedState(),
      child: const MaterialApp(home: ShukubaScreen()),
    ));

    expect(find.text('枚方宿の宿場印'), findsOneWidget);
    expect(find.text('2027年1月24日 に手に入れました'), findsOneWidget);
    expect(find.text('今の位'), findsOneWidget);
    expect(find.textContaining('次の「飛脚」まで'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(shukubaHistory), 200);
    expect(find.text(shukubaHistory), findsOneWidget);
  });

  testWidgets('最後のQRを読むと「宿場印を受け取る」が出て、宿場印の画面が開く。スタンプ帳からも開ける', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    reduceMotion(tester);

    await tester.pumpWidget(const GojushichitsugiApp());
    await startApp(tester);

    // 1〜4か所目は読むだけ（クイズは「あとで」）。5か所目でそろう
    for (final shop in shops.take(4)) {
      await scanDemo(tester, shop.name);
      expect(find.text('宿場印を受け取る'), findsNothing);
    }
    await scanDemo(tester, shops.last.name);
    expect(find.text('宿場印を手に入れました。'), findsOneWidget);

    await tester.tap(find.text('宿場印を受け取る'));
    await tester.pumpAndSettle();
    expect(find.text('宿場印 獲得！'), findsOneWidget);

    // 戻ってスタンプ帳を開き、宿場印のカードを押す
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_book));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('枚方宿の宿場印'),
      200,
      scrollable: find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first,
    );
    await tester.tap(find.text('枚方宿の宿場印'));
    await tester.pumpAndSettle();
    expect(find.byType(ShukubaScreen), findsOneWidget);
    // スタンプ帳から開いたときは、お祝いの言葉は出さない
    expect(find.text('宿場印 獲得！'), findsNothing);
  });
}
