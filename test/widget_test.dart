// スタート画面 → ホーム（地図）と、起動時の画面の流れのテスト

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gojushichitsugi_meguri/main.dart';
import 'package:gojushichitsugi_meguri/screens/settings_screen.dart';

// スタート画面の「はじめる」で、ホームまで進む（ほかのテストでも使う）
Future<void> startApp(WidgetTester tester) async {
  await tester.tap(find.text('はじめる'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('初めて起動しても、名前の入力はなく「はじめる」でそのままホームへ進む', (tester) async {
    await tester.pumpWidget(const GojushichitsugiApp());

    expect(find.image(const AssetImage('assets/images/title_logo.png')), findsOneWidget);
    expect(find.text('0/5'), findsOneWidget);

    await startApp(tester);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('枚方宿'), findsOneWidget);
    expect(find.text('スタンプ 0 / 5'), findsOneWidget);

    // スタンプ帳はタブから開ける
    await tester.tap(find.byIcon(Icons.menu_book));
    await tester.pumpAndSettle();
    expect(find.text(' / 5'), findsOneWidget);
  });

  testWidgets('スタート画面の歯車から設定画面が開く', (tester) async {
    await tester.pumpWidget(const GojushichitsugiApp());
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    expect(find.text('使い方を見る'), findsOneWidget);
    expect(find.text('お名前'), findsNothing);
  });

  testWidgets('小さい画面（iPhone SE）でも、スタート画面がはみ出さない', (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GojushichitsugiApp());
    // はみ出しがあると、ここで例外として報告される
    expect(tester.takeException(), isNull);
    expect(find.text('はじめる'), findsOneWidget);
  });

  testWidgets('動きを減らす設定のときは、ロゴとキャッチコピーを最初から出す', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(const GojushichitsugiApp());
    for (final target in [find.byType(Image), find.textContaining('街を巡って')]) {
      final fade = tester.widget<FadeTransition>(
          find.ancestor(of: target, matching: find.byType(FadeTransition)).first);
      expect(fade.opacity.value, 1);
    }
  });

  testWidgets('「集めたもの」はアプリの中に入らずに開き、戻るとタイトル画面に戻る', (tester) async {
    await tester.pumpWidget(const GojushichitsugiApp());
    await tester.tap(find.text('集めたもの'));
    await tester.pumpAndSettle();

    // スタンプ帳が開き、タブでクーポンに切り替えられる。アプリの中の下タブは出ない
    expect(find.text(' / 5'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text('クーポン'));
    await tester.pumpAndSettle();
    expect(find.text('獲得クーポン'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('はじめる'), findsOneWidget);
  });

  testWidgets('アプリの中の設定から、タイトル画面に戻れる', (tester) async {
    await tester.pumpWidget(const GojushichitsugiApp());
    await startApp(tester);
    // ホーム（地図）には設定ボタンがないので、スタンプ帳を開いてから設定を開く
    await tester.tap(find.byIcon(Icons.menu_book));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();

    // 設定の一番下にあるので、見えるところまでスクロールする
    final backToTitle = find.text('タイトル画面に戻る');
    await tester.scrollUntilVisible(backToTitle, 200,
        scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first);
    await tester.ensureVisible(backToTitle);
    await tester.pumpAndSettle();

    // 「いいえ」なら設定画面のまま
    await tester.tap(backToTitle);
    await tester.pumpAndSettle();
    expect(find.text('タイトル画面に戻りますか？'), findsOneWidget);
    await tester.tap(find.text('いいえ'));
    await tester.pumpAndSettle();
    expect(find.text('タイトル画面に戻りますか？'), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('はじめる'), findsNothing);

    // 「はい」でタイトル画面に戻る
    await tester.tap(backToTitle);
    await tester.pumpAndSettle();
    await tester.tap(find.text('はい'));
    await tester.pumpAndSettle();
    expect(find.text('はじめる'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    // 戻る先が残っていない（タイトル画面だけになっている）
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('タイトル画面から開いた設定には「タイトル画面に戻る」を出さない', (tester) async {
    await tester.pumpWidget(const GojushichitsugiApp());
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    expect(find.text('使い方を見る'), findsOneWidget);
    expect(find.text('タイトル画面に戻る'), findsNothing);
  });

  testWidgets('「使い方」でめぐりの流れが表示される', (tester) async {
    await tester.pumpWidget(const GojushichitsugiApp());
    await tester.tap(find.text('使い方'));
    await tester.pumpAndSettle();
    expect(find.text('協力店のQRを読む'), findsOneWidget);
  });
}
