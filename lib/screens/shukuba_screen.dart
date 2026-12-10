import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_state.dart';
import '../theme.dart';
import '../widgets/river_boat.dart';
import '../widgets/shukuba_seal.dart';
import '../widgets/wa_parts.dart';

// 枚方宿の説明文。
// ※ 本番前に、枚方信用金庫様・チームで内容を確認すること
const shukubaHistory =
    '枚方宿は、江戸時代の東海道五十七次のうち、56番目の宿場町です。'
    '京都と大坂を結ぶ京街道の途中にあり、旅人が泊まったり休んだりしました。\n\n'
    '淀川を行き来する「三十石船」の中継地としてもにぎわい、'
    '船の客に「食らわんか」と声をかけて餅や酒を売った「くらわんか舟」が名物でした。\n\n'
    '当時の船宿「鍵屋」の建物は、今も「市立枚方宿鍵屋資料館」として残っています。';

// 宿場印の画面。全部の地点のスタンプがそろったときと、スタンプ帳の宿場印のカードから開く。
// celebrate が true のとき（そろった直後）は、印が押される動きとお祝いの言葉を出す
class ShukubaScreen extends StatelessWidget {
  const ShukubaScreen({super.key, this.celebrate = false});

  final bool celebrate;

  // ほかの画面から開くときに使う。下のタブの上に重ねて出し、「戻る」で元の画面に戻る
  static Future<void> open(BuildContext context, {bool celebrate = false}) {
    return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ShukubaScreen(celebrate: celebrate)));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final rank = appState.currentRank;
    final obtainedAt = appState.shukubaObtainedAt;

    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.paper, title: const Text('宿場印')),
      body: SeigaihaBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              if (celebrate) ...[
                Text(
                  '宿場印 獲得！',
                  textAlign: TextAlign.center,
                  style: minchoStyle.copyWith(fontSize: 32, color: AppColors.shu),
                ),
                const SizedBox(height: 4),
                Text('枚方宿のスタンプを、すべて集めました。', textAlign: TextAlign.center, style: minchoStyle.copyWith(fontSize: 18)),
                const SizedBox(height: 16),
              ],
              Center(
                child: celebrate
                    ? ShukubaSealPress(color: rank.color, size: 180)
                    : ShukubaSeal(color: rank.color, size: 180),
              ),
              const SizedBox(height: 20),
              Text('枚方宿の宿場印', textAlign: TextAlign.center, style: minchoStyle.copyWith(fontSize: 26)),
              const SizedBox(height: 4),
              if (obtainedAt != null)
                Text(
                  '${obtainedAt.year}年${obtainedAt.month}月${obtainedAt.day}日 に手に入れました',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: AppColors.inkSoft),
                ),
              const SizedBox(height: 20),

              _Section(
                title: '宿場印とは',
                child: const Text(
                  '枚方宿の地点をすべてめぐった人だけがもらえる印です。'
                  '印の色は、歩いた距離で決まる「位」の色です。歩いて位が上がると、印の色も変わります。',
                  style: TextStyle(fontSize: 18, height: 1.6),
                ),
              ),
              const SizedBox(height: 16),

              _Section(
                title: '今の位と色',
                child: _RankList(appState: appState),
              ),
              const SizedBox(height: 16),

              _Section(
                title: '枚方宿について',
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 淀川を船が流れていく絵。船と船頭の内側は、カードの紙の色で塗る
                    RiverBoat(background: WashiCard.paper),
                    SizedBox(height: 8),
                    Text(shukubaHistory, style: TextStyle(fontSize: 18, height: 1.6)),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              WoodTagButton(label: '戻る', primary: true, onPressed: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    );
  }
}

// 見出し付きの和紙のカード
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return WashiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: minchoStyle.copyWith(fontSize: 20)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

// 位の一覧。今の位に印を付け、次の位まであと何kmかを出す
class _RankList extends StatelessWidget {
  const _RankList({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final current = appState.currentRank;
    final next = appState.nextRank;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final r in ranks)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(color: r.color, borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 56,
                  child: Text(
                    r.label,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: r.key == current.key ? FontWeight.w700 : FontWeight.normal,
                      color: r.key == current.key ? AppColors.ink : AppColors.inkSoft,
                    ),
                  ),
                ),
                Text('${r.minKm.round()}km〜', style: const TextStyle(fontSize: 16, color: AppColors.inkSoft)),
                const Spacer(),
                if (r.key == current.key)
                  const Text(
                    '今の位',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.shu),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text(
          next == null
              ? 'いちばん上の位です。おめでとうございます！'
              : '次の「${next.label}」まで、あと ${(next.minKm - appState.distanceKm).toStringAsFixed(1)}km です。',
          style: const TextStyle(fontSize: 18, height: 1.5),
        ),
      ],
    );
  }
}
