import 'package:flutter/material.dart';

// 宿場印は位の色で「枚方宿」と角枠だけを描く。
class ShukubaSeal extends StatelessWidget {
  const ShukubaSeal({super.key, required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.06,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.06),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: size * 0.03),
        ),
        child: FittedBox(
          // 元の600×600の印から、屋根と外枠を避けて上部の筆文字だけを表示。
          child: SizedBox(
            width: 470,
            height: 156,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -55,
                  top: -34,
                  width: 600,
                  height: 600,
                  child: ClipPath(
                    clipper: const _LetteringClipper(),
                    child: Image.asset(
                      'assets/shukuba/seal.png',
                      color: color,
                      colorBlendMode: BlendMode.srcIn,
                      semanticLabel: '枚方宿',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LetteringClipper extends CustomClipper<Path> {
  const _LetteringClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(45, 32)
    ..lineTo(555, 32)
    ..lineTo(555, 165)
    ..lineTo(525, 165)
    ..lineTo(525, 184)
    ..lineTo(522, 189)
    ..lineTo(506, 189)
    ..lineTo(503, 186)
    ..lineTo(473, 186)
    ..lineTo(470, 188)
    ..lineTo(440, 188)
    ..lineTo(436, 190)
    ..lineTo(45, 190)
    ..close();

  @override
  bool shouldReclip(_LetteringClipper oldClipper) => false;
}

// 宿場印を手に入れた瞬間に、上から「ポン」と押される動き。
// 端末の設定で動きを減らしている人には、動かさずに出す
class ShukubaSealPress extends StatelessWidget {
  const ShukubaSealPress({super.key, required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final seal = ShukubaSeal(color: color, size: size);
    if (MediaQuery.of(context).disableAnimations) return seal;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        // 大きい状態から元の大きさへ
        child: Transform.scale(scale: 2 - t, child: child),
      ),
      child: seal,
    );
  }
}
