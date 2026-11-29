// 전체 화면 구조: 캘린더 · 공고 탐색 · 청약 조건 · 즐겨찾기 · 설정.
// 모바일은 하단 내비게이션, 넓은 화면(900px 이상)은 왼쪽 내비게이션 레일. 각 화면 상태는 탭을 옮겨도 유지한다.
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import 'announcement_list.dart';
import 'calendar_page.dart';
import 'common.dart';
import 'favorites_page.dart';
import 'guide_page.dart';
import 'labels.dart';
import 'settings_page.dart';
import 'sources_page.dart';

class AppShell extends StatefulWidget {
  final AppState app;
  final DateTime today;
  const AppShell({super.key, required this.app, required this.today});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;
  DataStatus? status;
  bool statusLoaded = false;

  static const _tabs = [
    (Icons.calendar_month_outlined, Icons.calendar_month, '캘린더'),
    (Icons.search, Icons.search, '공고 탐색'),
    (Icons.menu_book_outlined, Icons.menu_book, '청약 조건'),
    (Icons.star_outline_rounded, Icons.star_rounded, '즐겨찾기'),
    (Icons.tune_outlined, Icons.tune, '설정'),
  ];

  @override
  void initState() {
    super.initState();
    // 상태 파일은 따로 읽는다(실패해도 달력·목록에 영향 없음)
    widget.app.repo.status().then((s) {
      if (!mounted) return;
      setState(() {
        status = s;
        statusLoaded = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final pages = [
      CalendarPage(
        app: widget.app,
        today: widget.today,
        onManageFavorites: () => setState(() => tab = 3),
      ),
      AnnouncementList(app: widget.app, status: status),
      GuidePage(app: widget.app),
      FavoritesPage(app: widget.app, onApplied: () => setState(() => tab = 0)),
      SettingsPage(app: widget.app, status: status, statusLoaded: statusLoaded),
    ];
    final body = IndexedStack(index: tab, children: pages);
    final appBar = AppBar(
      toolbarHeight: 60,
      titleSpacing: 16,
      title: AppTitle(
        subtitle: MediaQuery.sizeOf(context).width >= 420
            ? '청약홈 · LH · 마이홈 · SH 모집 일정'
            : null,
      ),
      actions: [
        IconButton(
          tooltip: '데이터 출처 및 이용 안내',
          onPressed: () => showSourcesPage(context, status),
          icon: const Icon(Icons.info_outline, color: AppColors.navy),
        ),
        const SizedBox(width: 4),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1),
      ),
    );
    if (wide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: tab,
              labelType: NavigationRailLabelType.all,
              minWidth: 84,
              groupAlignment: -0.9,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: [
                for (final (icon, sel, label) in _tabs)
                  NavigationRailDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(sel, color: AppColors.navy),
                    label: Text(label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: SafeArea(child: body)),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: appBar,
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          for (final (icon, sel, label) in _tabs)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(sel, color: AppColors.navy),
              label: label,
            ),
        ],
      ),
    );
  }
}
