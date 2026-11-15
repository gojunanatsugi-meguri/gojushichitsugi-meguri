import 'package:flutter/material.dart';

// マスコット（くらわんか舟の船頭の少年）の顔。場面に合わせて表情を変える
enum MascotFace {
  smile('face_smile'), // にっこり：スタンプをもらったとき
  wink('face_wink'), // ウインク：正解・全部そろったとき
  surprised('face_surprised'), // びっくり：不正解のとき
  ganbaru('face_ganbaru'); // がんばる：クイズに答えるとき

  const MascotFace(this.file);
  final String file;
}

class Mascot extends StatelessWidget {
  const Mascot({super.key, required this.face, this.size = 64});

  final MascotFace face;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/mascot/${face.file}.png',
      width: size,
      height: size,
      // 読み上げでは飾りとして飛ばす
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
    );
  }
}
