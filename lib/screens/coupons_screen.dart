import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_state.dart';
import '../theme.dart';
import '../widgets/app_header.dart';
import '../widgets/used_hanko.dart';
import '../widgets/wa_parts.dart';

class CouponsScreen extends StatefulWidget {
  const CouponsScreen({super.key, this.showSettings = true});

  // タイトル画面の「集めたもの」から開いたときは、設定ボタンを出さない
  final bool showSettings;

  @override
  State<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends State<CouponsScreen> {
  // いま使ったクーポンの店ID。このクーポンにだけ、判子が押される動きをつける
  // （アプリを開き直したときに、使用済みの判子が全部動き出さないように）
  String? _justUsedShopId;

  // 一度使うと元に戻せないので、押し間違いを防ぐために確認をはさむ
  Future<void> _confirmUse(BuildContext context, Shop shop) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('「${shop.name}」のクーポンを使いますか？'),
        content: const Text('お店の方の前で押してください。\n使ったクーポンは元に戻せません。', style: TextStyle(fontSize: 18)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('戻る', style: TextStyle(fontSize: 18)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('使う', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      setState(() => _justUsedShopId = shop.id);
      context.read<AppState>().useCoupon(shop.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      body: SeigaihaBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TitleWithSettings(
                showSettings: widget.showSettings,
                child: const Text(
                  '獲得クーポン',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
              const SizedBox(height: 4),
              const Text('お店で「このクーポンを使う」を押して、この画面をお店の方に見せてください。', style: TextStyle(color: AppColors.inkSoft)),
              const SizedBox(height: 20),

              if (appState.obtainedCoupons.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Text(
                    'まだクーポンがありません。QRを読み取ってクイズに正解すると、ここに増えていきます。',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.inkSoft),
                  ),
                )
              else
                ...appState.obtainedCoupons.map((coupon) {
                  final usedAt = appState.couponUsedAt[coupon.id];
                  return _CouponCard(
                    shop: coupon,
                    usedAt: usedAt,
                    animateHanko: coupon.id == _justUsedShopId,
                    onUse: () => _confirmUse(context, coupon),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _CouponCard extends StatelessWidget {
  const _CouponCard({required this.shop, required this.usedAt, required this.animateHanko, required this.onUse});

  final Shop shop;
  final DateTime? usedAt;
  final bool animateHanko;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final used = usedAt != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, c) {
              final ticketHeight = c.maxWidth / _Ticket.ratio;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // 使用済みは色を薄くして、まだ使えるクーポンと見分けやすくする
                  Opacity(
                    opacity: used ? 0.55 : 1,
                    child: _Ticket(shop: shop, used: used),
                  ),
                  // 判子は薄くせず、引換券の右側に重ねて押す
                  if (used)
                    Positioned(
                      // 店名とクーポンの内容（真ん中）にかからないよう、右端に寄せる
                      right: 0,
                      top: ticketHeight * 0.1,
                      child: UsedHanko(size: ticketHeight * 0.8, animate: animateHanko),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          if (used)
            // 店員さんが一目で「いつ使ったか」を確かめられるように日時も出す
            Text(
              '使用済み（${_formatDateTime(usedAt!)}）',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
            )
          else
            WoodTagButton(label: 'このクーポンを使う', primary: true, onPressed: onUse),
        ],
      ),
    );
  }
}

// 引換券の部分。筆で描いた枠（黒1色の絵）を藍色に塗りかえ、真ん中に店名とクーポンの内容を書く。
// 枠の絵は引き伸ばすと筆の線がゆがむので、絵と同じ縦横の比（約3:1）で出す
class _Ticket extends StatelessWidget {
  const _Ticket({required this.shop, required this.used});

  final Shop shop;
  final bool used;

  static const ratio = 1200 / 393;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: ratio,
      child: LayoutBuilder(
        builder: (context, c) {
          return Stack(
            children: [
              // 枠の内側を紙の色で塗る（後ろの青海波の模様が、文字の後ろに透けないように）
              Positioned(
                left: c.maxWidth * 0.05,
                right: c.maxWidth * 0.05,
                top: c.maxHeight * 0.13,
                bottom: c.maxHeight * 0.13,
                child: const ColoredBox(color: WashiCard.paper),
              ),
              Positioned.fill(
                child: Image.asset(
                  'assets/coupon/frame.png',
                  fit: BoxFit.fill,
                  color: used ? AppColors.inkSoft : AppColors.indigo,
                  colorBlendMode: BlendMode.srcIn,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              // 枠の線や飾りに文字がかからないよう、内側に余白をとる（絵を測った割合）
              Padding(
                padding: EdgeInsets.fromLTRB(
                  c.maxWidth * 0.16,
                  c.maxHeight * 0.21,
                  c.maxWidth * 0.12,
                  c.maxHeight * 0.19,
                ),
                // 文字を大きくする設定の端末でも、枠からはみ出さないよう縮める
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(shop.name, style: minchoStyle.copyWith(fontSize: 20)),
                        const SizedBox(height: 2),
                        Text(
                          shop.coupon,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.indigo),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _formatDateTime(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.month}月${t.day}日 ${two(t.hour)}:${two(t.minute)}';
}
