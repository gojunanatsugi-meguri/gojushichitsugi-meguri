import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

// 使ったクーポンに押す「使用済」の判子。朱色の二重丸に、明朝の「使用済」。
// 斜めに傾けて、お店の人が押したように見せる。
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
      angle: -0.28,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.05),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.shu, width: size * 0.05),
        ),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.shu, width: size * 0.02),
          ),
          child: Text(
            '使用済',
            style: minchoStyle.copyWith(fontSize: size * 0.24, color: AppColors.shu, letterSpacing: size * 0.01),
          ),
        ),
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
