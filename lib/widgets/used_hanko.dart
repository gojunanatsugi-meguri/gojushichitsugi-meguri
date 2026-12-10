import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

// 使ったクーポンに押す「使用済」の判子。巻物に押す封印のような、四角い角印。
// 朱肉で手押ししたように、ふちを少しゆがませ、かすれと小さなインクの飛び散りを入れる。
// 文字は縦書きの「使用済」（Reggae One）。斜めに傾けて、お店の人が押したように見せる。
// animate が true のときは、上から落ちてきて「ポン」と押される動きをする（クーポンを使った直後だけ）。
// 端末の設定で動きを減らしている人には、動かさずに押した状態で出す
class UsedHanko extends StatefulWidget {
  const UsedHanko({super.key, required this.size, this.animate = false});

  final double size;
  final bool animate;

  @override
  State<UsedHanko> createState() => _UsedHankoState();
}

class _UsedHankoState extends State<UsedHanko> with SingleTickerProviderStateMixin {
  // 動きは短く（0.5秒）。押したあとに操作を待たせない
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: widget.animate ? 0 : 1,
  );

  // 0〜0.6：大きく薄い状態から落ちてくる、0.6〜0.8：少し沈む、0.8〜1：戻る
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 2.4, end: 0.92).chain(CurveTween(curve: Curves.easeIn)), weight: 60),
    TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.03).chain(CurveTween(curve: Curves.easeOut)), weight: 20),
    TweenSequenceItem(tween: Tween(begin: 1.03, end: 1.0), weight: 20),
  ]).animate(_controller);

  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.5, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.animate) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 1;
        return;
      }
      _controller.forward();
      // 押された瞬間に、スマホを軽くふるわせる
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) HapticFeedback.mediumImpact();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final mark = Transform.rotate(
      angle: -0.2,
      // 判子は絵として描くので、読み上げ用に「使用済」と名前を付けておく
      child: Semantics(
        label: '使用済',
        child: CustomPaint(size: Size.square(size), painter: const _HankoPainter()),
      ),
    );

    return AnimatedBuilder(
      animation: _controller,
      // 朱肉で押したように、少しだけ透かす
      builder: (context, child) => Opacity(
        opacity: _opacity.value * 0.9,
        child: Transform.scale(scale: _scale.value, child: child),
      ),
      child: mark,
    );
  }
}

// 角印の絵。毎回同じ形になるよう、ゆがみ・かすれの位置は決まった種（seed）から作る
class _HankoPainter extends CustomPainter {
  const _HankoPainter();

  static const _text = '使用済';

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final ink = Paint()
      ..color = AppColors.shu
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    // かすれ（インクが乗らなかったところ）を判子の中だけで抜くため、判子を1枚の層にまとめて描く
    canvas.saveLayer(Offset.zero & size, Paint());

    // 外の太い枠と、内の細い枠。手で押したように、ふちを少しゆがませる
    canvas.drawPath(
      _wobblyRect(Rect.fromLTWH(s * 0.06, s * 0.06, s * 0.88, s * 0.88), s * 0.012, 11),
      ink..strokeWidth = s * 0.08,
    );
    canvas.drawPath(
      _wobblyRect(Rect.fromLTWH(s * 0.135, s * 0.135, s * 0.73, s * 0.73), s * 0.006, 23),
      ink..strokeWidth = s * 0.022,
    );

    // 縦書きの「使用済」。大きく、ふちをなぞって太くし、判子らしい重さを出す
    final charSize = s * 0.225;
    const fallback = ['Shippori Mincho', 'Hiragino Mincho ProN', 'Yu Mincho', 'serif'];
    for (var i = 0; i < _text.length; i++) {
      for (final paintText in [
        // 1回目：太いふち（文字を太らせる）
        Paint()
          ..color = AppColors.shu
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.018
          ..strokeJoin = StrokeJoin.round,
        // 2回目：中を塗る
        Paint()..color = AppColors.shu,
      ]) {
        final tp = TextPainter(
          text: TextSpan(
            text: _text[i],
            style: TextStyle(
              fontFamily: 'Reggae One',
              fontFamilyFallback: fallback,
              fontSize: charSize,
              height: 1,
              foreground: paintText,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset((s - tp.width) / 2, s * 0.155 + i * s * 0.232));
        tp.dispose();
      }
    }

    // かすれ：小さな点と、こすれたような短い線を抜く
    final rnd = math.Random(7);
    final erase = Paint()..blendMode = BlendMode.dstOut;
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(
        Offset(s * (0.04 + rnd.nextDouble() * 0.92), s * (0.04 + rnd.nextDouble() * 0.92)),
        s * (0.004 + rnd.nextDouble() * 0.012),
        erase,
      );
    }
    final streak = Paint()
      ..blendMode = BlendMode.dstOut
      ..strokeWidth = s * 0.008
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final start = Offset(s * (0.05 + rnd.nextDouble() * 0.7), s * (0.05 + rnd.nextDouble() * 0.9));
      canvas.drawLine(start, start + Offset(s * (0.06 + rnd.nextDouble() * 0.08), s * 0.01), streak);
    }

    // 判子のまわりに、少しだけインクが飛び散る
    final drop = Paint()..color = AppColors.shu;
    for (final (x, y, r) in const [(0.02, 0.9, 0.018), (0.97, 0.12, 0.012), (0.9, 0.99, 0.01), (0.07, 0.02, 0.008)]) {
      canvas.drawCircle(Offset(s * x, s * y), s * r, drop);
    }

    canvas.restore();
  }

  // 少しゆがんだ四角。辺に沿って点を置き、内外に少しずつずらして結ぶ
  static Path _wobblyRect(Rect r, double jitter, int seed) {
    final rnd = math.Random(seed);
    double j() => (rnd.nextDouble() - 0.5) * 2 * jitter;
    final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    final path = Path();
    for (var c = 0; c < 4; c++) {
      final a = corners[c], b = corners[(c + 1) % 4];
      const steps = 8;
      for (var k = 0; k < steps; k++) {
        final p = Offset.lerp(a, b, k / steps)!;
        final q = Offset(p.dx + j(), p.dy + j());
        if (c == 0 && k == 0) {
          path.moveTo(q.dx, q.dy);
        } else {
          path.lineTo(q.dx, q.dy);
        }
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _HankoPainter oldDelegate) => false;
}
