import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_state.dart';
import '../theme.dart';
import '../widgets/how_to_sheet.dart';
import 'collection_screen.dart';
import 'root_screen.dart';
import 'settings_screen.dart';

// 画面の番号（AppState.goToTab の番号。ホームは地図の画面）
const _tabHome = 4;

// 端末に明朝体がなくてもゴシック体にならないよう、アプリに入れた「しっぽり明朝」を使う。
// 入れてある太さは w600 だけなので、太さもそれに合わせる
final _mincho = minchoStyle.copyWith(fontFamily: 'Shippori Mincho', fontWeight: FontWeight.w600);

// 画面の配置。後ろの景色をロゴやボタンに合わせて描くときにも使う
const _sidePadding = 20.0;
const _topHeight = 8.0 + 72; // 上の余白＋進捗などの列
const _startButtonHeight = 64.0;
const _subButtonHeight = 48.0;
const _buttonGap = 12.0;
const _buttonsHeight = _startButtonHeight + _buttonGap + _subButtonHeight;
const _logoAspect = 1384 / 1348; // title_logo.png の横÷縦
const _copyHeight = 12.0 + 23; // ロゴとの間＋キャッチコピー
const _logoAlignY = -0.5; // ロゴを真ん中より少し上に置く（-1 が一番上、0 が真ん中）

// ボタンの下の余白。縦に余裕がある画面ほど広げて、ボタンが下に寄りすぎないようにする。
// contentHeight は、ノッチやホームバーの分を除いた画面の高さ
double _bottomPadding(double contentHeight) => ((contentHeight - 640) * 0.32).clamp(20.0, 48.0);

// アプリを開くと毎回最初に出る画面。ボタンを押すと、そのまま各画面へ進む
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  void _open(BuildContext context, int tab) {
    context.read<AppState>().goToTab(tab);
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const RootScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final safe = MediaQuery.paddingOf(context);
    final bottomPadding = _bottomPadding(MediaQuery.sizeOf(context).height - safe.vertical);

    return Scaffold(
      body: CustomPaint(
        painter: _SceneryPainter(safe),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(_sidePadding, 8, _sidePadding, bottomPadding),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _Stats(appState: appState)),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: '設定',
                      padding: const EdgeInsets.all(10),
                      icon: const Icon(Icons.settings, color: AppColors.inkSoft, size: 36),
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                    ),
                  ],
                ),
                const Expanded(child: Align(alignment: Alignment(0, _logoAlignY), child: _TitleLogo())),
                // 角を斜めに切って、木札のような形にする
                SizedBox(
                  width: 270,
                  height: _startButtonHeight,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.indigoDeep,
                      shape: const BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
                    ),
                    onPressed: () => _open(context, _tabHome),
                    child: Text('はじめる', style: _mincho.copyWith(fontSize: 26, color: Colors.white, letterSpacing: 4)),
                  ),
                ),
                const SizedBox(height: _buttonGap),
                Row(
                  children: [
                    Expanded(
                      child: _SubButton(
                        icon: Icons.menu_book,
                        label: '集めたもの',
                        // アプリの中には入らず、タイトルの上に重ねて開く（戻るとタイトルに戻る）
                        onPressed: () => Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => const CollectionScreen())),
                      ),
                    ),
                    Container(width: 1, height: 24, color: AppColors.inkSoft.withValues(alpha: 0.4)),
                    Expanded(
                      child: _SubButton(icon: Icons.help_outline, label: '使い方', onPressed: () => showHowTo(context)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 画面の後ろの景色（薄い雲・遠くの山・宿場町の屋根並み）。
// ロゴの文字のフチは背景と同じ色なので、フチが見えないよう、ロゴの文字の後ろには描かない
class _SceneryPainter extends CustomPainter {
  const _SceneryPainter(this.safe);

  // ノッチやホームバーの分の余白
  final EdgeInsets safe;

  static final _far = Color.lerp(AppColors.paper, AppColors.line, 0.5)!;
  static final _near = Color.lerp(AppColors.paper, AppColors.line, 0.95)!;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final controlsTop =
        size.height - safe.bottom - _buttonsHeight - _bottomPadding(size.height - safe.vertical);
    final ground = controlsTop - 10;

    // キャッチコピーの下から地面までの高さ。景色がキャッチコピーにかからないよう、これに合わせて高さを決める
    final logoHeight = (w - _sidePadding * 2) / _logoAspect;
    final slack = math.max(0.0, controlsTop - safe.top - _topHeight - logoHeight - _copyHeight);
    final gap = slack * (1 - _logoAlignY) / 2 - 10;
    final k = (gap - 8).clamp(0.0, 90.0);

    _clouds(canvas, w, safe.top + _topHeight);

    // 遠くの山。左右を高くし、中央はキャッチコピーにかからない高さにする
    final hills = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, ground - 110 - k * 0.8)
      ..quadraticBezierTo(w * 0.14, ground - 98 - k * 0.8, w * 0.3, ground - k * 0.6)
      ..quadraticBezierTo(w * 0.5, ground - k * 1.15, w * 0.7, ground - k * 0.6)
      ..quadraticBezierTo(w * 0.86, ground - 118 - k, w, ground - 140 - k)
      ..lineTo(w, size.height)
      ..close();
    canvas.drawPath(hills, Paint()..color = _far);

    // 屋根並み。左右対称にならないよう、左に3軒寄せ、中央を空けて、右に2軒置く。
    // 両端の家は画面の外まで続けて、端にすき間が出ないようにする
    canvas.drawRect(Rect.fromLTRB(0, ground, w, size.height), Paint()..color = _near);
    // (左端, 右端, 地面からの高さ)。左端と右端は、画面の幅を1としたときの位置
    final houses = [
      (-0.10, 0.165, 52 + k * 0.3),
      (0.19, 0.31, k * 0.72),
      (0.335, 0.425, k * 0.52),
      (0.66, 0.81, k * 0.6),
      (0.89, 1.10, 40 + k * 0.3),
    ];
    for (final (left, right, height) in houses) {
      if (height < 24) continue; // 低すぎて家に見えないときは描かない
      _house(canvas, Rect.fromLTRB(w * left, ground - height, w * right, ground));
    }
  }

  // 左右の端から伸びる雲。進捗などの列とロゴの文字にかからない場所に置く。
  // top は進捗などの列の下端
  void _clouds(Canvas canvas, double w, double top) {
    final paint = Paint()..color = _far;
    canvas.drawPath(_cloud(upper: w * 0.32, notch: w * 0.1, lower: w * 0.2).shift(Offset(0, top + 4)), paint);

    // 右の雲は、左の端から伸びる形を左右反転して描く
    canvas.save();
    canvas.translate(w, top + 26);
    canvas.scale(-1, 1);
    canvas.drawPath(_cloud(upper: w * 0.11, notch: w * 0.05, lower: w * 0.19), paint);
    canvas.restore();
  }

  // ロゴの雲と同じ、横長の丸い雲を2本重ねて、間に丸いくぼみを入れた形。
  // 左端（x = 0）は画面の外まで続ける。upper・lower は上下の雲の右端、notch はくぼみの奥の位置
  Path _cloud({required double upper, required double notch, required double lower}) {
    const h1 = 14.0, gap = 7.0, h2 = 13.0;
    const left = -20.0;
    return Path()
      ..moveTo(left, 0)
      ..lineTo(upper - h1 / 2, 0)
      ..arcToPoint(Offset(upper - h1 / 2, h1), radius: const Radius.circular(h1 / 2))
      ..lineTo(notch + gap / 2, h1)
      ..arcToPoint(Offset(notch + gap / 2, h1 + gap), radius: const Radius.circular(gap / 2), clockwise: false)
      ..lineTo(lower - h2 / 2, h1 + gap)
      ..arcToPoint(Offset(lower - h2 / 2, h1 + gap + h2), radius: const Radius.circular(h2 / 2))
      ..lineTo(left, h1 + gap + h2)
      ..close();
  }

  // 2階建ての町家。屋根と、1階のひさしと、格子窓
  void _house(Canvas canvas, Rect r) {
    final fill = Paint()..color = _near;
    const roof = 13.0;
    canvas.drawRect(Rect.fromLTRB(r.left + 2, r.top + roof, r.right - 2, r.bottom), fill);
    void eave(double y, double inset, double out, double height) => canvas.drawPath(
          Path()
            ..moveTo(r.left + inset, y)
            ..lineTo(r.right - inset, y)
            ..lineTo(r.right + out, y + height)
            ..lineTo(r.left - out, y + height)
            ..close(),
          fill,
        );
    eave(r.top, 7, 4, roof);
    eave(r.top + roof + 17, 2, 4, 7);

    final lattice = Paint()
      ..color = AppColors.paper
      ..strokeWidth = 1.5;
    for (var x = r.left + 10; x <= r.right - 10; x += 5) {
      canvas.drawLine(Offset(x, r.top + roof + 4), Offset(x, r.top + roof + 13), lattice);
    }
  }

  @override
  bool shouldRepaint(covariant _SceneryPainter oldDelegate) => oldDelegate.safe != safe;
}

// アプリの題字のロゴ（背景は透明）とキャッチコピー。
// 離れないようにひとまとまりにして、空いている場所の少し上寄りに出す。狭いときはロゴを縮める。
// 画面を開いたときに1回だけ、ロゴ → キャッチコピーの順にふわっと出す
class _TitleLogo extends StatefulWidget {
  const _TitleLogo();

  @override
  State<_TitleLogo> createState() => _TitleLogoState();
}

class _TitleLogoState extends State<_TitleLogo> with SingleTickerProviderStateMixin {
  static const _logo = AssetImage('assets/images/title_logo.png');

  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  late final Animation<double> _logoFade =
      CurvedAnimation(parent: _controller, curve: const Interval(0, 0.5, curve: Curves.easeOut));
  late final Animation<double> _logoScale = Tween(begin: 0.9, end: 1.0)
      .animate(CurvedAnimation(parent: _controller, curve: const Interval(0, 0.7, curve: Curves.easeOutCubic)));
  late final Animation<double> _copyFade =
      CurvedAnimation(parent: _controller, curve: const Interval(0.55, 1, curve: Curves.easeOut));

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // スマホの設定で動きを減らしている人には、動かさずに最初から出す
    if (MediaQuery.disableAnimationsOf(context)) {
      _started = true;
      _controller.value = 1;
      return;
    }
    if (_started) return;
    _started = true;
    // 画像を読み込む前に動き終わらないよう、読み込みが済んでから始める（読み込めなくても始まる）
    precacheImage(_logo, context, onError: (_, _) {}).then((_) {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: FadeTransition(
            opacity: _logoFade,
            alwaysIncludeSemantics: true,
            child: ScaleTransition(
              scale: _logoScale,
              child: const Image(
                image: _logo,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                // 画面読み上げ用
                semanticLabel: '東海道五十七次めぐり',
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FadeTransition(
          opacity: _copyFade,
          alwaysIncludeSemantics: true,
          child: Text('― 街を巡って、歴史をたどる ―', style: _mincho.copyWith(fontSize: 16)),
        ),
      ],
    );
  }
}

// 進捗・今の位・本日の歩数。浮いて見えないよう、枠や白い背景は付けず、画面に直接置く
class _Stats extends StatelessWidget {
  const _Stats({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.place_outlined, '進捗', '${appState.stampedCheckpointIds.length}/${checkpoints.length}'),
      (Icons.workspace_premium_outlined, '今の位', appState.currentRank.label),
      // 歩数の取得ができるまでは表示しない
      (Icons.directions_walk, '本日', '${appState.todaySteps}歩'),
    ];

    return SizedBox(
      height: 72,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const _StatsDivider(),
            // 設定ボタンの横で幅が狭いので、入りきらないときは縮めて1行に収める。
            // 歩数のけた数が増えても項目名まで小さくならないよう、上下を別々に縮める
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          Icon(items[i].$1, size: 18, color: AppColors.shu),
                          const SizedBox(width: 4),
                          Text(items[i].$2, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(items[i].$3, style: _mincho.copyWith(fontSize: 22, height: 1.2)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// 進捗・位・歩数の間の細い線
class _StatsDivider extends StatelessWidget {
  const _StatsDivider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 44, color: AppColors.inkSoft.withValues(alpha: 0.3));
}

class _SubButton extends StatelessWidget {
  const _SubButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _subButtonHeight,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.indigoDeep,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 24),
        label: Text(label, style: const TextStyle(fontSize: 18, color: AppColors.ink)),
      ),
    );
  }
}
