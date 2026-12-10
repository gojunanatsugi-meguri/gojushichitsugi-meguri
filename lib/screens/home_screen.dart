import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_state.dart';
import '../models/route_guide.dart';
import '../theme.dart';
import '../widgets/app_header.dart';
import '../widgets/shukuba_seal.dart';
import '../widgets/stamp_mark.dart';
import '../widgets/wa_parts.dart';
import 'shukuba_screen.dart';

// スタンプ帳。地点ごとのスタンプを図鑑のように並べ、まだのものは空き枠で見せる
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.showSettings = true});

  // タイトル画面の「集めたもの」から開いたときは、設定ボタンを出さない
  final bool showSettings;

  void _showDetail(BuildContext context, AppState appState, Checkpoint cp) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: WashiCard.paper,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _StampDetail(appState: appState, checkpoint: cp),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final rank = appState.currentRank;
    final stampedCount = appState.stampedCheckpointIds.length;

    return Scaffold(
      body: SeigaihaBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TitleWithSettings(
                showSettings: showSettings,
                child: const Text(
                  'スタンプ帳',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
              const SizedBox(height: 4),
              const Text('枚方宿を歩いて、宿場印を集めよう。', style: TextStyle(color: AppColors.inkSoft)),
              const SizedBox(height: 16),

              _RankCard(appState: appState, rank: rank),

              const SizedBox(height: 20),

              // 集めた数
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('枚方宿', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text(
                    '$stampedCount',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.shu),
                  ),
                  Text(' / ${checkpoints.length}', style: const TextStyle(fontSize: 16, color: AppColors.inkSoft)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: checkpoints.isEmpty ? 0 : stampedCount / checkpoints.length,
                  minHeight: 8,
                  backgroundColor: AppColors.line,
                  color: AppColors.shu,
                ),
              ),
              const SizedBox(height: 16),

              // 図鑑の一覧
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.8,
                children: [
                  for (final cp in checkpoints)
                    _StampCard(
                      checkpoint: cp,
                      stampedAt: appState.stampedAt[cp.id],
                      onTap: () => _showDetail(context, appState, cp),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              // 宿場印。全部そろうと開く
              _ShukubaCard(completed: appState.allStamped, rank: rank),
            ],
          ),
        ),
      ),
    );
  }
}

// 位のカード（歩いた距離と位）
class _RankCard extends StatelessWidget {
  const _RankCard({required this.appState, required this.rank});

  final AppState appState;
  final Rank rank;

  @override
  Widget build(BuildContext context) {
    return WashiCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(color: rank.color, borderRadius: BorderRadius.circular(999)),
            child: Text(
              rank.label,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),
          // 累計の歩数は数字だけを大きく太くして目立たせる（けた数が増えても1行に収める）
          const Text('これまでの歩数', style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 16, color: AppColors.inkSoft),
                children: [
                  TextSpan(
                    text: _withComma(appState.stepCount),
                    style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: AppColors.indigoDeep),
                  ),
                  const TextSpan(text: ' 歩'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: appState.rankProgress / 100,
              minHeight: 10,
              backgroundColor: AppColors.line,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 6),
          // バーの左端に歩いた距離、右端にゴールの距離を置く
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${appState.distanceKm.toStringAsFixed(1)}km',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
              const Text('550km', style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            ],
          ),
          // 位が上がる様子を確かめるためのボタン。デバッグ実行のときだけ出す
          if (kDebugMode) ...[
            const SizedBox(height: 12),
            const Text('デモ用（開発中だけ表示）', style: TextStyle(fontSize: 13, color: AppColors.inkSoft)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: WoodTagButton(label: '+10km', compact: true, onPressed: () => appState.addDemoDistance(10)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: WoodTagButton(label: '+50km', compact: true, onPressed: () => appState.addDemoDistance(50)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// 12345 → 12,345
String _withComma(int n) => n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

String _dateLabel(DateTime d) => '${d.month}月${d.day}日';

// まだ押していないスタンプの空き枠
class _EmptyMark extends StatelessWidget {
  const _EmptyMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.paper,
        border: Border.all(color: AppColors.line, width: 3),
      ),
      child: Text(
        '？',
        style: TextStyle(fontSize: size * 0.36, color: AppColors.line, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _StampCard extends StatelessWidget {
  const _StampCard({required this.checkpoint, required this.stampedAt, required this.onTap});

  final Checkpoint checkpoint;
  final DateTime? stampedAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final got = stampedAt != null;
    // 和紙の地に茶色の枠。まだのものは枠も地もうすくする
    return Material(
      color: got ? WashiCard.paper : WashiCard.paper.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(3),
      child: InkWell(
        borderRadius: BorderRadius.circular(3),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: got ? WashiCard.edge : WashiCard.edge.withValues(alpha: 0.35), width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'No.${checkpoint.order.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, fontWeight: FontWeight.w700),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final size = (c.biggest.shortestSide * 0.9).clamp(40.0, 120.0);
                    return Center(
                      child: got ? StampMark(order: checkpoint.order, size: size) : _EmptyMark(size: size),
                    );
                  },
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  spotName(checkpoint),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: got ? AppColors.ink : AppColors.inkSoft,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  got ? _dateLabel(stampedAt!) : '-',
                  style: TextStyle(fontSize: 14, color: got ? AppColors.shu : AppColors.inkSoft),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 図鑑の1件を押したときの詳しい内容
class _StampDetail extends StatelessWidget {
  const _StampDetail({required this.appState, required this.checkpoint});

  final AppState appState;
  final Checkpoint checkpoint;

  @override
  Widget build(BuildContext context) {
    final at = appState.stampedAt[checkpoint.id];
    final got = at != null;
    final quiz = checkpoint.quiz;
    final result = appState.quizResults[checkpoint.id];
    // 答えたクイズは、下に問題と答えを出すので、ここでは答える前の状態だけを出す
    final quizText = quiz == null || result != null
        ? null
        : !got
        ? 'スタンプを押すと挑戦できます'
        : 'まだ答えていません';

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          Center(child: got ? StampMark(order: checkpoint.order, size: 140) : const _EmptyMark(size: 140)),
          const SizedBox(height: 16),
          Text(
            'No.${checkpoint.order.toString().padLeft(2, '0')}　${spotName(checkpoint)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          const SizedBox(height: 8),
          // お店のジャンル（和菓子店・カフェなど）は、項目名を付けずに札のように出す
          Center(child: _GenreTag(text: spotCategory(checkpoint))),
          const SizedBox(height: 12),
          _DetailRow(label: '押した日', value: got ? _dateLabel(at) : '-'),
          _DetailRow(label: '場所', value: checkpoint.name),
          if (quizText != null) _DetailRow(label: 'クイズ', value: quizText),
          if (quiz != null && result != null) ...[const SizedBox(height: 16), _QuizReview(quiz: quiz, correct: result)],
          if (!got) ...[
            const SizedBox(height: 12),
            const Text(
              '地点のQRを読むと、スタンプが押されます。',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.inkSoft),
            ),
          ],
        ],
      ),
    );
  }
}

// 答えたクイズのふり返り。問題と選択肢を出し、正しい答えに印を付ける
class _QuizReview extends StatelessWidget {
  const _QuizReview({required this.quiz, required this.correct});

  final Quiz quiz;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    return WashiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'クイズ',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
              ),
              const Spacer(),
              Text(
                correct ? '正解' : '不正解',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: correct ? AppColors.shu : AppColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            quiz.question,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          const SizedBox(height: 10),
          for (final option in quiz.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    option == quiz.correctAnswer ? Icons.check_circle : Icons.circle_outlined,
                    color: option == quiz.correctAnswer ? AppColors.indigo : AppColors.line,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      option == quiz.correctAnswer ? '$option（解答）' : option,
                      style: TextStyle(
                        fontSize: 17,
                        color: option == quiz.correctAnswer ? AppColors.ink : AppColors.inkSoft,
                        fontWeight: option == quiz.correctAnswer ? FontWeight.w700 : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// 小さな札。藍色の四角に、白抜きの文字（枠線・角の丸みなし）
class _GenreTag extends StatelessWidget {
  const _GenreTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      color: AppColors.indigo,
      child: Text(
        text,
        style: const TextStyle(fontSize: 15, color: Colors.white, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: const TextStyle(color: AppColors.inkSoft)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 16))),
        ],
      ),
    );
  }
}

// 宿場印のカード。全部の地点のスタンプがそろうと開き、押すと宿場印の画面に進む。
// 印の色は位の色（shukuba_seal.dart）
class _ShukubaCard extends StatelessWidget {
  const _ShukubaCard({required this.completed, required this.rank});

  final bool completed;
  final Rank rank;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: completed ? WashiCard.paper : WashiCard.paper.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(3),
      child: InkWell(
        borderRadius: BorderRadius.circular(3),
        // まだそろっていないときは押せない
        onTap: completed ? () => ShukubaScreen.open(context) : null,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
              color: completed ? AppColors.shu : WashiCard.edge.withValues(alpha: 0.35),
              width: completed ? 2.2 : 1.6,
            ),
          ),
          child: Row(
            children: [
              completed
                  ? ShukubaSeal(color: rank.color, size: 64)
                  : Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.line, width: 2),
                      ),
                      child: const Icon(Icons.lock_outline, color: AppColors.inkSoft),
                    ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('枚方宿の宿場印', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      completed ? '今の位：${rank.label}（押すと詳しく見られます）' : 'スタンプを全部集めると手に入ります',
                      style: const TextStyle(color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              if (completed) const Icon(Icons.chevron_right, color: AppColors.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
