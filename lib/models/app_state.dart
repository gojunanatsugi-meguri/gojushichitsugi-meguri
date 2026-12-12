import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/progress_store.dart';
import 'meguri_data.dart';

// 画面側は今までどおり app_state.dart だけ import すればデータも使えるようにする
export 'meguri_data.dart';

class Rank {
  final String key;
  final String label;
  final Color _color;
  final Color? mobileAndWebColor;

  Color get color => kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS
      ? (mobileAndWebColor ?? _color)
      : _color;
  final double minKm;

  const Rank({
    required this.key,
    required this.label,
    required this._color,
    this.mobileAndWebColor,
    required this.minKm,
  });
}

// 位（ランク）の段階。歩いた距離(km)の累計で判定する
const List<Rank> ranks = [
  Rank(key: 'tabibito', label: '旅人', color: Color(0xFFB08D57), minKm: 0),
  Rank(key: 'hikyaku', label: '飛脚', color: Color(0xFF8C8C8C), minKm: 110),
  Rank(key: 'tonya', label: '問屋', color: Color(0xFFC9A227), mobileAndWebColor: Color(0xFF345B83), minKm: 220),
  Rank(key: 'honjin', label: '本陣', color: Color(0xFFC9A227), mobileAndWebColor: Color(0xFFB54735), minKm: 330),
  Rank(key: 'daimyo', label: '大名', color: Color(0xFFD4AF37), minKm: 440),
];

enum CheckInResult { newStamp, alreadyStamped }

class AppState extends ChangeNotifier {
  // 下タブの現在位置（0:スタンプ帳 1:QR読取 2:クイズ 3:クーポン 4:地図）
  int currentTabIndex = 0;

  void goToTab(int index) {
    currentTabIndex = index;
    notifyListeners();
  }
  // 始めた日時からの累計の歩数。今日の歩数は todaySteps を使う
  int get stepCount => (distanceKm / 0.00075).round();
  // デモ用の暫定値。実際は Health 連携プラグインから取得した歩数を距離に換算する
  double distanceKm = 0;
  // 今日（0時から今まで）の歩数
  int todaySteps = 0;
  DateTime startedAt = DateTime.now();
  // 地点ID → スタンプを獲得した日時。日時は、あとでサーバー側で
  // 「移動時間が短すぎないか」などを確かめるときに使えるよう残している
  final Map<String, DateTime> stampedAt = {};
  String? lastScannedCheckpointId;
  // 地点ID → 正解したか。クイズは1地点1回だけ（QRを読み直してもやり直せない）
  final Map<String, bool> quizResults = {};
  // 地点ID（正解したクイズ）→ 選んだ店ID。1問につきクーポンは1店だけ
  final Map<String, String> couponChoices = {};
  // 店ID → クーポンを使った日時。一度使ったクーポンは元に戻らない。
  // 日時は、店員さんが「いつ使ったか」を画面で確かめられるように残している
  final Map<String, DateTime> couponUsedAt = {};

  // 進み具合の保存先。null のとき（テストなど）は保存しない
  final ProgressStore? store;

  // 最初に入力してもらう名前（ニックネーム可）。未入力なら null
  String? playerName;

  static const playerNameMaxLength = 10;

  // 歩数から距離(km)を読む処理（main.dart から HealthService を渡す）。
  // null のとき（テストなど）は読まない。テスト環境にはヘルスケアがないため
  final Future<double> Function(DateTime since)? readDistanceKm;

  // 今日の歩数を読む処理。readDistanceKm と同じく、null のときは読まない
  final Future<int> Function()? readTodaySteps;

  bool _disposed = false;

  AppState({this.store, this.readDistanceKm, this.readTodaySteps}) {
    final saved = store?.load();
    if (saved != null) _restore(saved);
    final name = store?.loadPlayerName()?.trim();
    if (name != null && name.isNotEmpty) playerName = name;

    final savedStart = store?.loadStartedAt();
    if (savedStart != null) {
      startedAt = savedStart;            // 2回目以降：保存してある日時を使う
    } else {
      store?.saveStartedAt(startedAt);   // 初回：今の日時を保存する
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool get hasPlayerName => playerName != null;

  // 前後の空白は取り除く。空なら保存しない
  void setPlayerName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    playerName = trimmed.length > playerNameMaxLength ? trimmed.substring(0, playerNameMaxLength) : trimmed;
    store?.savePlayerName(playerName!);
    notifyListeners();
  }

  Set<String> get stampedCheckpointIds => stampedAt.keys.toSet();

  bool get allStamped => checkpoints.every((c) => stampedAt.containsKey(c.id));

  // 宿場印を手に入れた日時 ＝ 最後のスタンプを押した日時。まだそろっていなければ null。
  // スタンプの日時から決まるので、別に保存しなくてよい
  DateTime? get shukubaObtainedAt =>
      allStamped && stampedAt.isNotEmpty ? stampedAt.values.reduce((a, b) => a.isAfter(b) ? a : b) : null;

  List<Checkpoint> get unstampedCheckpoints => checkpoints.where((c) => !stampedAt.containsKey(c.id)).toList();

  List<Shop> get obtainedCoupons => couponChoices.values.map(findShopById).whereType<Shop>().toList();

  Rank get currentRank {
    Rank current = ranks.first;
    for (final r in ranks) {
      if (distanceKm >= r.minKm) current = r;
    }
    return current;
  }

  // 次の位。いちばん上の位なら null
  Rank? get nextRank => ranks.where((r) => r.minKm > distanceKm).firstOrNull;

  double get rankProgress => (distanceKm / 550 * 100).clamp(0, 100);

  void addDemoDistance(double km) {
    distanceKm = ((distanceKm + km) * 10).round() / 10;
    if (distanceKm > 550) distanceKm = 550;
    notifyListeners();
  }

  // アプリの起動時と、アプリに戻ってきたときに main.dart から呼ぶ
  // 累計と今日の歩数は別々に読み、片方が失敗しても、もう片方は更新する。
  // 許可の画面が重ならないよう、同時ではなく順番に読む
  Future<void> refreshSteps() async {
    await _refreshDistance();
    if (_disposed) return;
    await _refreshTodaySteps();
  }

  Future<void> _refreshTodaySteps() async {
    final read = readTodaySteps;
    if (read == null) return;
    final int steps;
    try {
      steps = await read();
    } catch (_) {
      // 読めないときは、今の歩数のままにする
      return;
    }
    if (_disposed) return;
    todaySteps = steps;
    notifyListeners();
  }

  Future<void> _refreshDistance() async {
    final read = readDistanceKm;
    if (read == null) return;
    final double km;
    try {
      km = await read(startedAt);
    } catch (_) {
      // ヘルスケア（Android はヘルスコネクト）が使えない端末でも落ちないよう、今の距離のままにする
      return;
    }
    if (_disposed) return;
    distanceKm = km > 550 ? 550 : km;
    notifyListeners();
  }

  // QRを読んで（必要なら位置確認も済ませて）到着が確定したときに呼ぶ
  CheckInResult checkIn(Shop shop, {DateTime? now}) {
    final isNew = !stampedAt.containsKey(shop.checkpointId);
    if (isNew) stampedAt[shop.checkpointId] = now ?? DateTime.now();
    lastScannedCheckpointId = shop.checkpointId;
    _changed();
    return isNew ? CheckInResult.newStamp : CheckInResult.alreadyStamped;
  }

  // すでに答えた地点の回答は上書きしない
  void answerQuiz(String checkpointId, String choice) {
    final quiz = findCheckpointById(checkpointId)?.quiz;
    if (quiz == null || quizResults.containsKey(checkpointId)) return;
    if (!stampedAt.containsKey(checkpointId)) return;
    quizResults[checkpointId] = choice == quiz.correctAnswer;
    _changed();
  }

  // クーポン候補は「次の地点」の協力店のうち、まだクーポンを持っていない店
  List<Shop> couponCandidates(String checkpointId) {
    final cp = findCheckpointById(checkpointId);
    final next = cp == null ? null : nextCheckpointOf(cp);
    if (next == null) return [];
    final owned = couponChoices.values.toSet();
    return shopsAt(next.id).where((s) => !owned.contains(s.id)).toList();
  }

  bool canChooseCoupon(String checkpointId) =>
      quizResults[checkpointId] == true && !couponChoices.containsKey(checkpointId);

  void chooseCoupon(String checkpointId, String shopId) {
    if (!canChooseCoupon(checkpointId)) return;
    if (!couponCandidates(checkpointId).any((s) => s.id == shopId)) return;
    couponChoices[checkpointId] = shopId;
    _changed();
  }

  bool isCouponUsed(String shopId) => couponUsedAt.containsKey(shopId);

  // お店でクーポンを使ったときに呼ぶ。持っていないクーポンや、使用済みのクーポンは使えない
  void useCoupon(String shopId, {DateTime? now}) {
    if (!couponChoices.containsValue(shopId)) return;
    if (isCouponUsed(shopId)) return;
    couponUsedAt[shopId] = now ?? DateTime.now();
    _changed();
  }

  // 開発用：めぐりの進み具合を最初からにする
  void resetProgress() {
    stampedAt.clear();
    quizResults.clear();
    couponChoices.clear();
    couponUsedAt.clear();
    lastScannedCheckpointId = null;
    _changed();
  }

  void _changed() {
    store?.save(toJson());
    notifyListeners();
  }

  Map<String, dynamic> toJson() => {
        'stampedAt': stampedAt.map((k, v) => MapEntry(k, v.toIso8601String())),
        'lastScannedCheckpointId': lastScannedCheckpointId,
        'quizResults': quizResults,
        'couponChoices': couponChoices,
        'couponUsedAt': couponUsedAt.map((k, v) => MapEntry(k, v.toIso8601String())),
      };

  // 地点やクイズのデータが変わって、保存済みのIDが存在しなくなっていても落ちないよう、
  // 今のデータにあるIDだけを読み込む
  void _restore(Map<String, dynamic> json) {
    bool knownCp(String id) => findCheckpointById(id) != null;

    final stamped = json['stampedAt'];
    if (stamped is Map) {
      for (final e in stamped.entries) {
        final at = DateTime.tryParse('${e.value}');
        if (knownCp('${e.key}') && at != null) stampedAt['${e.key}'] = at;
      }
    }
    final last = json['lastScannedCheckpointId'];
    if (last is String && stampedAt.containsKey(last)) lastScannedCheckpointId = last;

    final results = json['quizResults'];
    if (results is Map) {
      for (final e in results.entries) {
        if (stampedAt.containsKey('${e.key}') && e.value is bool) quizResults['${e.key}'] = e.value as bool;
      }
    }
    final choices = json['couponChoices'];
    if (choices is Map) {
      for (final e in choices.entries) {
        if (quizResults['${e.key}'] == true && findShopById('${e.value}') != null) {
          couponChoices['${e.key}'] = '${e.value}';
        }
      }
    }
    // 持っているクーポンの使用記録だけを読み込む
    final used = json['couponUsedAt'];
    if (used is Map) {
      for (final e in used.entries) {
        final at = DateTime.tryParse('${e.value}');
        if (couponChoices.containsValue('${e.key}') && at != null) couponUsedAt['${e.key}'] = at;
      }
    }
  }
}
