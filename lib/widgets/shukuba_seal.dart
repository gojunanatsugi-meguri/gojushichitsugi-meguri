import 'package:flutter/material.dart';

import '../theme.dart';

// 宿場印の見た目。地点のスタンプ（丸）と見分けがつくよう、四角い角印にする。
// 色は位（ランク）の色。歩いて位が上がると、印の色も変わる。
// 絵（assets/shukuba/seal.png）は黒1色なので、srcIn で位の色に塗りかえる
class ShukubaSeal extends StatelessWidget {
  const ShukubaSeal({super.key, required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      // 少し傾けて、手で押したように見せる
      angle: -0.06,
      child: Image.asset(
        'assets/shukuba/seal.png',
        width: size,
        height: size,
        color: color,
        colorBlendMode: BlendMode.srcIn,
        // 絵が読めないときは、文字だけの印を出す
        errorBuilder: (_, _, _) => _TextSeal(color: color, size: size),
      ),
    );
  }
}

// 絵がないときの代わり。四角い枠に「枚方宿」の縦書き
class _TextSeal extends StatelessWidget {
  const _TextSeal({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final char = minchoStyle.copyWith(fontSize: size * 0.24, color: color, height: 1.05);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.04),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.04),
        border: Border.all(color: color, width: size * 0.05),
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: color, width: size * 0.015),
        ),
        // 小さく出すとき（スタンプ帳のカード）にはみ出さないよう、枠に合わせて縮める
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 縦書きの「枚方宿」
              Text('枚', style: char),
              Text('方', style: char),
              Text('宿', style: char),
              SizedBox(height: size * 0.02),
              Text(
                '五十七次めぐり',
                style: TextStyle(fontSize: size * 0.07, color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
