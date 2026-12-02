import 'package:flutter/material.dart';
import '../theme.dart';
import 'coupons_screen.dart';
import 'home_screen.dart';

// タイトル画面の「集めたもの」から開く画面。
// アプリの中（はじめる）には入らずに、スタンプ帳とクーポンをタブで切り替えて見られる。
// 左上の戻るボタンで、タイトル画面に戻る
class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.paper,
        appBar: AppBar(
          backgroundColor: AppColors.paper,
          title: const Text('集めたもの', style: TextStyle(fontWeight: FontWeight.w700)),
          bottom: const TabBar(
            labelColor: AppColors.indigoDeep,
            unselectedLabelColor: AppColors.inkSoft,
            indicatorColor: AppColors.indigoDeep,
            labelStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            unselectedLabelStyle: TextStyle(fontSize: 18),
            tabs: [
              Tab(icon: Icon(Icons.menu_book), text: 'スタンプ帳'),
              Tab(icon: Icon(Icons.confirmation_number), text: 'クーポン'),
            ],
          ),
        ),
        // それぞれの画面は、アプリの中のタブと同じものを使う（設定ボタンは出さない）
        body: const TabBarView(
          children: [HomeScreen(showSettings: false), CouponsScreen(showSettings: false)],
        ),
      ),
    );
  }
}
