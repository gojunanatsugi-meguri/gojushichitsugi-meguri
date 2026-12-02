import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme.dart';

// 淀川を、船頭が棹（さお）をさして船を進める絵。宿場印の画面の「枚方宿について」で使う。
//
// 動き方：
// ・船は真ん中に置いたまま、波に合わせてゆっくり上下に揺れる
// ・川の波の線が左から右へ流れる（船は左を向いているので、左へ進んでいるように見える）。
//   奥の波ほどゆっくり流し、遠近感を出す。棹で押したときは、少しだけ速く流れる
// ・向こう岸の景色は、波よりもっとゆっくり流す（遠くのものほど遅く見えるため）
// ・船頭は2枚の絵（棹を前に突いた・後ろまで押した）を、少し重ねながら切り替える
// ・船の後ろ（右）に引き波を出す
// 端末の設定で動きを減らしている人には、動かさずに出す
class RiverBoat extends StatefulWidget {
  const RiverBoat({super.key, this.height = 160, this.background = Colors.white});

  final double height;
  // 置く場所の背景の色。船と船頭の内側をこの色で塗る（宿場印の画面のカードは白）
  final Color background;

  @override
  State<RiverBoat> createState() => _RiverBoatState();
}

// 棹を1回さす時間
const _poleSeconds = 2.4;
// 川の流れの速さ（1秒に動く量）
const _flowSpeed = 18.0;
// 向こう岸の景色の絵（2000×198）の縦横の比
const _farRatio = 2000 / 198;

class _RiverBoatState extends State<RiverBoat> with SingleTickerProviderStateMixin {
  // 経過した時間をそのまま使う（くり返しのつなぎ目で、景色が跳ばないように）
  late final Ticker _ticker = createTicker((elapsed) {
    setState(() => _seconds = elapsed.inMicroseconds / 1e6);
  });
  double _seconds = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _ticker.stop();
      _seconds = 0;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final h = widget.height;
    // 船の絵（600×510）の中で、甲板は上から71%、水面は89%のところ。
    // 水面が絵全体の89%の高さに来るように置き、その下にも手前の波を描く余白を残す
    final boatH = h * 0.8;
    final boatW = boatH * 600 / 510;
    // 向こう岸は、下の端が奥の波（76%）にくっつくように置く
    final farH = h * 0.42;
    final farW = farH * _farRatio;

    return ClipRect(
      child: SizedBox(
        height: h,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            return Builder(
              builder: (context) {
                final s = _seconds; // 経過した秒
                final p = (s % _poleSeconds) / _poleSeconds; // 棹をさす動きの進み（0〜1）
                // 前半は棹を前に突いた絵、後半は後ろまで押した絵。切り替えの前後は少し重ねる
                final pushed = still ? 1.0 : _blend(p);
                // 川の流れ：一定の速さ＋棹で押したときに少し速くなる分
                final flow = _flowSpeed * s + 6 * math.sin(2 * math.pi * s / _poleSeconds);
                final bob = still ? 0.0 : 2 * math.sin(2 * math.pi * s / 3);
                final tilt = still ? 0.0 : 0.012 * math.sin(2 * math.pi * s / 4);
                final boatLeft = (w - boatW) / 2;
                final boatTop = h * 0.89 - boatH * 0.89 + bob;

                // 向こう岸：絵と、左右反転した絵を交互に並べる（反転どうしは端がぴったりつながる）。
                // 波の0.15倍の速さで流す
                final farShift = (flow * 0.15) % (farW * 2);
                final farTiles = (w / farW).ceil() + 3;

                return Stack(
                  children: [
                    for (var i = 0; i < farTiles; i++)
                      Positioned(
                        left: farShift - farW * 2 + farW * i,
                        top: h * 0.76 - farH,
                        width: farW,
                        height: farH,
                        child: Transform.flip(flipX: i.isOdd, child: _far()),
                      ),
                    Positioned.fill(
                      child: CustomPaint(painter: _WaterPainter(flow: flow, front: false)),
                    ),
                    Positioned(
                      left: boatLeft,
                      top: boatTop,
                      width: boatW,
                      height: boatH,
                      child: Transform.rotate(
                        angle: tilt,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // 線画の内側を背景の色で塗って、後ろの波が透けて見えないようにする。
                            // 2つのポーズの塗りを両方とも出しておくと、切り替えのときに波がちらつかない
                            _fill('sendo_1_fill'),
                            _fill('sendo_2_fill'),
                            Opacity(key: const ValueKey('pose2'), opacity: 1 - pushed, child: _pose('sendo_2')),
                            Opacity(key: const ValueKey('pose1'), opacity: pushed, child: _pose('sendo_1')),
                          ],
                        ),
                      ),
                    ),
                    // 船の後ろ（右）の引き波
                    Positioned(
                      left: boatLeft + boatW * 0.95,
                      top: boatTop + boatH * 0.84,
                      child: CustomPaint(
                        size: Size(boatW * 0.6, boatH * 0.1),
                        painter: _WakePainter(flow: flow),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(painter: _WaterPainter(flow: flow, front: true)),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  // 遠くに見えるよう、うすい色で出す
  Widget _far() => Image.asset(
    'assets/scenery/far_bank.png',
    fit: BoxFit.fill,
    color: AppColors.ink.withValues(alpha: 0.4),
    colorBlendMode: BlendMode.srcIn,
    errorBuilder: (_, _, _) => const SizedBox(),
  );

  Widget _fill(String name) => Image.asset(
    'assets/scenery/$name.png',
    fit: BoxFit.contain,
    color: widget.background,
    colorBlendMode: BlendMode.srcIn,
    errorBuilder: (_, _, _) => const SizedBox(),
  );

  Widget _pose(String name) => Image.asset(
    'assets/scenery/$name.png',
    fit: BoxFit.contain,
    color: AppColors.ink,
    colorBlendMode: BlendMode.srcIn,
    errorBuilder: (_, _, _) => const SizedBox(),
  );
}

// 棹をさす動きの進み p（0〜1）から、「後ろまで押した絵」の濃さ（0〜1）を出す。
// 0.5 と 1.0 のところで、前後 0.06 の間に入れ替わる
double _blend(double p) {
  double step(double edge) => ((p - edge) / 0.06 + 0.5).clamp(0.0, 1.0);
  return step(0.5) - step(1.0) + (p < 0.03 ? 1 - (p / 0.06 + 0.5).clamp(0.0, 1.0) : 0);
}

// 波の線の決まった並び。この幅ごとに同じ並びをくり返す
const _tile = 216.0;

// 川の波。船の絵と同じく、細い横線を途切れ途切れに描く。
// front が true なら手前（船の下側にかぶる）、false なら奥
class _WaterPainter extends CustomPainter {
  const _WaterPainter({required this.flow, required this.front});

  final double flow;
  final bool front;

  // （高さの割合, 線の太さ, 濃さ, 流れる速さの倍率, 線の並びの種）
  // 奥の波は船体の高さ（甲板より下）にだけ描く。上に描くと、船頭の足や棹のすき間から見えて不自然になる
  static const _back = [(0.76, 0.9, 0.25, 0.5, 1), (0.81, 1.1, 0.35, 0.5, 2), (0.85, 1.3, 0.45, 1.0, 3)];
  static const _front = [(0.92, 1.5, 0.6, 1.0, 4), (0.98, 1.8, 0.7, 1.5, 5)];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (yr, width, alpha, speed, seed) in front ? _front : _back) {
      final paint = Paint()
        ..color = AppColors.ink.withValues(alpha: alpha)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      final strokes = _strokes(seed);
      final y = size.height * yr;
      final shift = (flow * speed) % _tile;
      for (var base = -_tile + shift; base < size.width; base += _tile) {
        for (final (x, len, dy) in strokes) {
          canvas.drawLine(Offset(base + x, y + dy), Offset(base + x + len, y + dy), paint);
        }
      }
    }
  }

  // 1つの並びの中の線（始まりの位置, 長さ, 上下のずれ）。毎回同じになるよう、種から作る
  static List<(double, double, double)> _strokes(int seed) {
    final r = math.Random(seed);
    final list = <(double, double, double)>[];
    var x = r.nextDouble() * 20;
    while (x < _tile - 20) {
      final len = 14 + r.nextDouble() * 46;
      if (x + len > _tile) break;
      list.add((x, len, (r.nextDouble() - 0.5) * 4));
      x += len + 18 + r.nextDouble() * 40;
    }
    return list;
  }

  @override
  bool shouldRepaint(covariant _WaterPainter old) => old.flow != flow || old.front != front;
}

// 船の後ろに広がる引き波。後ろへ行くほど上下に開き、うすくなる
class _WakePainter extends CustomPainter {
  const _WakePainter({required this.flow});

  final double flow;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 4;
    final gap = size.width / count;
    // 1秒に半分ずつずれる速さ
    final shift = ((flow / _flowSpeed * 0.5) % 1) * gap;
    for (var i = 0; i < count + 1; i++) {
      final x = i * gap + shift - gap;
      if (x < 0) continue;
      final t = x / size.width; // 0（船のすぐ後ろ）〜1（遠く）
      final paint = Paint()
        ..color = AppColors.ink.withValues(alpha: 0.55 * (1 - t))
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      final open = size.height * (0.15 + 0.35 * t);
      final len = gap * 0.6;
      final mid = size.height / 2;
      canvas.drawLine(Offset(x, mid - open), Offset(x + len, mid - open - 2), paint);
      canvas.drawLine(Offset(x, mid + open), Offset(x + len, mid + open + 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WakePainter old) => old.flow != flow;
}
