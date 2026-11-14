import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

// 淀川を船がゆっくり流れていく絵。宿場印の画面の「枚方宿について」で使う。
// 川の波は筆の線のように太さを変えて描き、少しずつ流す。船は左から右へ進み、波に合わせて小さく揺れる。
// 端末の設定で動きを減らしている人には、動かさずに、船を真ん中に止めて出す
class RiverBoat extends StatefulWidget {
  const RiverBoat({super.key, this.height = 130});

  final double height;

  @override
  State<RiverBoat> createState() => _RiverBoatState();
}

class _RiverBoatState extends State<RiverBoat> with SingleTickerProviderStateMixin {
  // 船が画面の左端から右端まで進むのにかかる時間。ゆっくり眺められるよう長めにする
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(seconds: 16));

  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.of(context).disableAnimations;
    if (_still) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final boatW = h * 1.05;
    final boatH = boatW * 423 / 700; // 船の絵の縦横の比

    return ClipRect(
      child: SizedBox(
        height: h,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                // 揺れは、進む時間とは別の速さにして、決まった形に見えないようにする
                final wave = math.sin(t * 2 * math.pi * 7);
                // 船は画面の外（左）から入って、外（右）へ出ていく
                final x = -boatW + (w + boatW) * t;
                return Stack(
                  children: [
                    // 奥の波（船の後ろ）
                    Positioned.fill(
                      child: CustomPaint(painter: _WavesPainter(phase: t, front: false)),
                    ),
                    Positioned(
                      left: x,
                      top: h * 0.42 - boatH * 0.5 + wave * 3,
                      child: Transform.rotate(
                        angle: wave * 0.03,
                        child: Image.asset(
                          'assets/scenery/boat.png',
                          width: boatW,
                          height: boatH,
                          color: AppColors.ink,
                          colorBlendMode: BlendMode.srcIn,
                          errorBuilder: (_, _, _) => SizedBox(width: boatW, height: boatH),
                        ),
                      ),
                    ),
                    // 手前の波（船の下側に少しかぶせて、水に浮いているように見せる）
                    Positioned.fill(
                      child: CustomPaint(painter: _WavesPainter(phase: t, front: true)),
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
}

// 横に流れる波。front が true なら手前の2本、false なら奥の2本を描く
class _WavesPainter extends CustomPainter {
  const _WavesPainter({required this.phase, required this.front});

  final double phase;
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    // （高さの割合, 線の太さ, 波の長さ, 流れる速さ, 濃さ）
    const back = [(0.30, 1.6, 90.0, 1.0, 0.35), (0.48, 2.2, 120.0, 1.5, 0.5)];
    const near = [(0.72, 3.0, 150.0, 2.0, 0.7), (0.90, 2.0, 110.0, 2.5, 0.45)];
    for (final (yr, width, length, speed, alpha) in front ? near : back) {
      final paint = Paint()
        ..color = AppColors.indigo.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final y = size.height * yr;
      final shift = phase * length * speed * 4;
      // 波を短い線に分けて描き、場所によって太さを変えて筆の線のように見せる
      const step = 6.0;
      for (var x = -step; x < size.width + step; x += step) {
        double yAt(double px) => y + math.sin((px + shift) / length * 2 * math.pi) * 4;
        final s = (math.sin((x + shift) / length * math.pi) + 1) / 2; // 0〜1
        // 波の山のあたりは線を切って、途切れ途切れの筆づかいにする
        if (s > 0.9) continue;
        paint.strokeWidth = width * (0.5 + s);
        canvas.drawLine(Offset(x, yAt(x)), Offset(x + step, yAt(x + step)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WavesPainter old) => old.phase != phase || old.front != front;
}
