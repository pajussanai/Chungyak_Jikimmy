import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'data/repository.dart';
import 'ui/app_shell.dart';
import 'ui/theme.dart';

void main() {
  final app = AppState(CalendarRepository(httpFetcher()), DateTime.now());
  app.init(); // 저장된 즐겨찾기·관심 공고와 공고 목록을 불러온다(화면은 바로 띄우고 도착하면 갱신)
  runApp(ChungyakJikimmyApp(app: app));
}

class ChungyakJikimmyApp extends StatelessWidget {
  final AppState app;
  final DateTime? today; // 시험용 고정 날짜
  const ChungyakJikimmyApp({super.key, required this.app, this.today});

  @override
  Widget build(BuildContext context) {
    final now = today ?? DateTime.now();
    return MaterialApp(
      title: '청약지키미',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: AppShell(app: app, today: DateTime(now.year, now.month, now.day)),
    );
  }
}
