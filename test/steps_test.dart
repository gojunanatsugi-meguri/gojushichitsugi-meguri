// 歩数（距離）の読み取りのテスト。ヘルスケアの代わりに、決まった値を返す処理を渡して確かめる

import 'package:flutter_test/flutter_test.dart';

import 'package:gojushichitsugi_meguri/models/app_state.dart';

void main() {
  test('読み取った距離が反映される', () async {
    final s = AppState(readDistanceKm: (_) async => 3.2);
    await s.refreshSteps();
    expect(s.distanceKm, 3.2);
  });

  test('550km より多くても 550km で止まる', () async {
    final s = AppState(readDistanceKm: (_) async => 600);
    await s.refreshSteps();
    expect(s.distanceKm, 550);
  });

  test('読み取りに失敗しても落ちず、今の距離のまま', () async {
    final s = AppState(readDistanceKm: (_) async => throw Exception('ヘルスケアが使えない'));
    await s.refreshSteps();
    expect(s.distanceKm, 0);
  });

  test('読み取る処理を渡さなければ、ヘルスケアに問い合わせない', () async {
    final s = AppState();
    await s.refreshSteps();
    expect(s.distanceKm, 0);
  });

  test('今日の歩数と累計の歩数を別々に持つ', () async {
    final s = AppState(readDistanceKm: (_) async => 7.5, readTodaySteps: () async => 1234);
    await s.refreshSteps();
    expect(s.todaySteps, 1234);
    expect(s.stepCount, 10000);
  });

  test('累計が読めなくても、今日の歩数は更新される', () async {
    final s = AppState(
      readDistanceKm: (_) async => throw Exception('累計が読めない'),
      readTodaySteps: () async => 1234,
    );
    await s.refreshSteps();
    expect(s.todaySteps, 1234);
    expect(s.distanceKm, 0);
  });

  test('今日の歩数が読めなくても、累計は更新される', () async {
    final s = AppState(
      readDistanceKm: (_) async => 7.5,
      readTodaySteps: () async => throw Exception('今日の歩数が読めない'),
    );
    await s.refreshSteps();
    expect(s.todaySteps, 0);
    expect(s.stepCount, 10000);
  });

  test('デモ用に距離を足しても、今日の歩数は変わらない', () {
    final s = AppState()..addDemoDistance(10);
    expect(s.todaySteps, 0);
  });
}
