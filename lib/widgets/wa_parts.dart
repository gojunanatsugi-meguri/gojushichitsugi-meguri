import 'package:flutter/material.dart';

import '../theme.dart';

// 和の部品（試作）。絵の画像は使わず、すべてコードで描く。
// ・SeigaihaBackground：青海波（せいがいは）の模様の下地
// ・SeigaihaBackdrop：画面の中身の後ろに青海波を敷く
// ・WoodTagButton：木札の形のボタン
// ・WashiCard：和紙のような地に、細い二重の枠のカード

// 見出しと木札のボタンの書体。角ばった太い「Reggae One」。
// この書体にない文字は、しっぽり明朝 → 端末の明朝の順で代わりに出す。
// 長い文章（問題文・説明）は読みやすさを優先して、今までどおり明朝のままにする
const _waFallback = ['Shippori Mincho', 'Hiragino Mincho ProN', 'Yu Mincho', 'Noto Serif JP', 'serif'];

const waHeading = TextStyle(fontFamily: 'Reggae One', fontFamilyFallback: _waFallback, color: AppColors.ink);

// 長い文章用の明朝（アプリ全体は Reggae One なので、読みやすさを優先したい説明文だけこれにする）
const waBody = TextStyle(
  fontFamily: 'Shippori Mincho',
  fontFamilyFallback: ['Hiragino Mincho ProN', 'Yu Mincho', 'Noto Serif JP', 'serif'],
  fontWeight: FontWeight.w600,
  fontSize: 18,
  height: 1.6,
  color: AppColors.ink,
);

// 画面の一番上の見出し（スタンプ帳・QR読取・クイズ・獲得クーポン）
const waScreenTitle = TextStyle(
  fontFamily: 'Reggae One',
  fontFamilyFallback: _waFallback,
  fontSize: 26,
  color: AppColors.ink,
);

// 画面の中身（child）の後ろに、青海波の下地を敷く
class SeigaihaBackdrop extends StatelessWidget {
  const SeigaihaBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: IgnorePointer(child: SeigaihaBackground())),
        child,
      ],
    );
  }
}

// 和紙のような地の色に、細い茶色の二重の枠。白くて丸いカード（AppCard）の代わりに使う
class WashiCard extends StatelessWidget {
  const WashiCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  static const paper = Color(0xFFFFFCF5);
  static const edge = Color(0xFF8A6A44);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: paper,
        border: Border.all(color: edge, width: 1.6),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(border: Border.all(color: edge.withValues(alpha: 0.45), width: 0.8)),
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 青海波
// ---------------------------------------------------------------------------

// 画面いっぱいに、青海波の模様をうすく敷く。文字が読みにくくならないよう、線の色はうすくする
class SeigaihaBackground extends StatelessWidget {
  const SeigaihaBackground({
    super.key,
    this.radius = 26,
    this.lineColor = const Color(0x1F2B4A63), // 藍色をうすく
    this.baseColor = AppColors.paper,
  });

  final double radius;
  final Color lineColor;
  final Color baseColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SeigaihaPainter(radius: radius, lineColor: lineColor, baseColor: baseColor),
      size: Size.infinite,
    );
  }
}

class _SeigaihaPainter extends CustomPainter {
  const _SeigaihaPainter({required this.radius, required this.lineColor, required this.baseColor});

  final double radius;
  final Color lineColor;
  final Color baseColor;

  @override
  void paint(Canvas canvas, Size size) {
    // 模様は端からはみ出して描くので、描く範囲を画面の中に切りそろえる
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = baseColor);
    final fill = Paint()..color = baseColor;
    final line = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.07;

    // 半円を、半分ずつずらしながら上から順に重ねていく。
    // あとから描く下の段が、上の段の下半分をかくして、うろこのような模様になる
    final rowStep = radius / 2;
    var row = 0;
    for (var y = -radius; y < size.height + radius; y += rowStep, row++) {
      final shift = row.isOdd ? radius : 0.0;
      for (var x = -radius * 2 + shift; x < size.width + radius * 2; x += radius * 2) {
        final c = Offset(x, y);
        canvas.drawCircle(c, radius, fill);
        // 外から内へ、4重の輪
        for (var k = 4; k >= 1; k--) {
          canvas.drawCircle(c, radius * k / 4 - line.strokeWidth / 2, line);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SeigaihaPainter old) =>
      old.radius != radius || old.lineColor != lineColor || old.baseColor != baseColor;
}

// ---------------------------------------------------------------------------
// 木札のボタン
// ---------------------------------------------------------------------------

// 木札の形のボタン。上の両角を斜めに切り落とし、木目の線を入れる。
// primary は濃い木の色（いちばん押してほしいボタン）、それ以外は白木の色
// leading を渡すと、左に番号やアイコンを置き、文字は左寄せにする（クイズの選択肢など）。
// compact は、横に2つ並べる小さめのボタン用
class WoodTagButton extends StatefulWidget {
  const WoodTagButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.leading,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final Widget? leading;
  final bool compact;

  @override
  State<WoodTagButton> createState() => _WoodTagButtonState();
}

class _WoodTagButtonState extends State<WoodTagButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  Widget _content(Color color) {
    final style = waHeading.copyWith(
      fontSize: widget.compact ? 19 : 22,
      letterSpacing: widget.leading == null ? 2 : 1,
      height: 1.3,
      color: color,
    );
    final leading = widget.leading;
    if (leading == null) {
      return Center(
        child: Text(widget.label, textAlign: TextAlign.center, style: style),
      );
    }
    return Row(
      mainAxisAlignment: widget.compact ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        leading,
        SizedBox(width: widget.compact ? 6 : 14),
        if (widget.compact)
          Flexible(child: Text(widget.label, style: style))
        else
          Expanded(child: Text(widget.label, style: style)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final wood = widget.primary ? const Color(0xFFC08A4E) : const Color(0xFFEBD9B8);
    final grain = widget.primary ? const Color(0x66784818) : const Color(0x40A0703A);
    final text = widget.primary ? const Color(0xFF2A170A) : const Color(0xFF3B2714);

    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: widget.onPressed,
        // 押しているあいだは少しだけ沈む
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 80),
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: CustomPaint(
              painter: _WoodTagPainter(wood: wood, grain: grain, pressed: _pressed),
              child: ConstrainedBox(
                // 高齢の方でも押しやすい高さ
                constraints: BoxConstraints(minHeight: widget.compact ? 54 : 66, minWidth: double.infinity),
                child: Padding(
                  padding: widget.compact
                      ? const EdgeInsets.fromLTRB(12, 12, 12, 10)
                      : const EdgeInsets.fromLTRB(18, 16, 18, 14),
                  child: _content(text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WoodTagPainter extends CustomPainter {
  const _WoodTagPainter({required this.wood, required this.grain, required this.pressed});

  final Color wood;
  final Color grain;
  final bool pressed;

  @override
  void paint(Canvas canvas, Size size) {
    const cut = 14.0; // 角を切り落とす大きさ
    final w = size.width, h = size.height;
    final shape = Path()
      ..moveTo(cut, 0)
      ..lineTo(w - cut, 0)
      ..lineTo(w, cut)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..lineTo(0, cut)
      ..close();

    // 下に落ちる影（押すと影が小さくなる）
    if (!pressed) {
      canvas.drawPath(shape.shift(const Offset(0, 4)), Paint()..color = const Color(0x33000000));
    }
    canvas.drawPath(shape, Paint()..color = pressed ? Color.lerp(wood, Colors.black, 0.08)! : wood);

    // 木目：少しうねった横線を数本。毎回同じ形になるよう、位置は高さの割合で決めておく
    canvas.save();
    canvas.clipPath(shape);
    final g = Paint()
      ..color = grain
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const lines = [(0.22, 3.0, 0.0), (0.38, 2.0, 0.3), (0.63, 3.5, 0.6), (0.82, 2.5, 0.15)];
    for (final (yr, amp, phase) in lines) {
      final p = Path()..moveTo(0, h * yr);
      for (var x = 0.0; x <= w; x += 12) {
        final t = x / w;
        p.lineTo(x, h * yr + amp * _wave(t * 3 + phase));
      }
      canvas.drawPath(p, g);
    }
    canvas.restore();

    // ふちの太い線。濃い茶色を、ほんの少しずらして2回なぞり、手で描いたような線の太さのゆれを出す
    final edge = Paint()
      ..color = const Color(0xFF4A2F17)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.6;
    canvas.drawPath(shape, edge);
    canvas.drawPath(shape.shift(const Offset(0.7, 0.5)), edge..strokeWidth = 1.2);
  }

  // なだらかな山形の波（-1〜1）。木目の線のうねりに使う
  static double _wave(double v) {
    final f = v - v.floorToDouble();
    return f < 0.5 ? (f * 4 - 1) : (3 - f * 4);
  }

  @override
  bool shouldRepaint(covariant _WoodTagPainter old) => old.wood != wood || old.grain != grain || old.pressed != pressed;
}
