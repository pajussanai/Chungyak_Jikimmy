// 첫 화면: 월간 달력 + 선택한 날짜의 일정 목록. PC(900px 이상)는 좌우, 모바일은 위아래 배치.
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repository.dart';
import 'detail_sheet.dart';
import 'event_list.dart';
import 'labels.dart';
import 'month_calendar.dart';
import 'announcement_list.dart';
import 'sources_page.dart';

class HomePage extends StatefulWidget {
  final CalendarRepository repo;
  final DateTime? today; // 시험용 고정 날짜
  const HomePage({super.key, required this.repo, this.today});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final DateTime today;
  late DateTime month; // 표시 중인 달 1일
  late DateTime selected;
  MonthData? data;
  bool loading = true;
  String? error;
  DataStatus? status; // 수집 상태(없거나 읽기 실패면 null)
  bool statusLoaded = false;
  bool listView = false; // false: 달력, true: 통합 공고 목록

  @override
  void initState() {
    super.initState();
    final now = widget.today ?? DateTime.now();
    today = DateTime(now.year, now.month, now.day);
    month = DateTime(today.year, today.month);
    selected = today;
    _load();
    // 상태 파일은 달력과 따로 읽는다(실패해도 달력에 영향 없음)
    widget.repo.status().then((s) {
      if (!mounted) return;
      setState(() {
        status = s;
        statusLoaded = true;
      });
    });
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = await widget.repo.month(ymOf(month));
      if (!mounted) return;
      setState(() {
        data = d;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        data = null;
        loading = false;
        error = '$e';
      });
    }
  }

  void _moveMonth(int delta) {
    month = DateTime(month.year, month.month + delta);
    // 새 달의 1일(이번 달이면 오늘)을 선택
    selected = (month.year == today.year && month.month == today.month)
        ? today
        : month;
    _load();
  }

  void _goToday() {
    month = DateTime(today.year, today.month);
    selected = today;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final calendar = Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MonthHeader(
              month: month,
              onPrev: () => _moveMonth(-1),
              onNext: () => _moveMonth(1),
              onToday: _goToday,
            ),
            if (loading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.navy,
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  error!,
                  style: const TextStyle(color: AppColors.sunday),
                ),
              ),
            MonthCalendar(
              month: month,
              selected: selected,
              today: today,
              data: data,
              onSelect: (d) => setState(() => selected = d),
            ),
            const SizedBox(height: 8),
            const _Legend(),
          ],
        ),
      ),
    );
    void openSources() => showSourcesPage(context, status);
    final statusPanel = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StatusPanel(status: status, loaded: statusLoaded),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.navy),
          onPressed: openSources,
          icon: const Icon(Icons.info_outline, size: 18),
          label: const Text('데이터 출처 및 이용 안내'),
        ),
      ],
    );
    final list = EventList(
      date: selected,
      keyEvents: data?.keyEventsOn(ymdOf(selected)) ?? const [],
      ongoing: data?.ongoingOn(ymdOf(selected)) ?? const [],
      monthEvents: data?.monthPrecisionEvents ?? const [],
      hasMonthData: data != null || loading,
      onOpen: (e) => showDetail(context, widget.repo, e.ann),
    );

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text(
          '청약지키미',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
        ),
        bottom: _ViewTabs(
          listView: listView,
          onChange: (v) => setState(() => listView = v),
        ),
        actions: [
          if (MediaQuery.sizeOf(context).width >= 700)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '청약홈 · LH · 마이홈 · SH 모집 일정',
                  style: TextStyle(fontSize: 13, color: Colors.white70),
                ),
              ),
            ),
          IconButton(
            tooltip: '데이터 출처 및 이용 안내',
            onPressed: openSources,
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: listView
            ? AnnouncementList(repo: widget.repo, status: status)
            : wide
            ? Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                calendar,
                                const SizedBox(height: 12),
                                statusPanel,
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 2,
                          child: SingleChildScrollView(child: list),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  calendar,
                  const SizedBox(height: 8),
                  statusPanel,
                  const SizedBox(height: 16),
                  list,
                ],
              ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrev, onNext, onToday;
  const _MonthHeader({
    required this.month,
    required this.onPrev,
    required this.onNext,
    required this.onToday,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        IconButton(
          tooltip: '이전 달',
          visualDensity: VisualDensity.compact,
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left),
        ),
        // 좁은 화면에서는 제목을 줄여 넘침을 막는다
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${month.year}년 ${month.month}월',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: '다음 달',
          visualDensity: VisualDensity.compact,
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right),
        ),
        const Spacer(),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            side: const BorderSide(color: AppColors.navy),
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          onPressed: onToday,
          child: const Text('오늘'),
        ),
      ],
    ),
  );
}

/// 마지막 수집 시각과 출처별 수집 결과(status.json). 없으면 안내만 하고 달력은 그대로 쓴다.
class _StatusPanel extends StatelessWidget {
  final DataStatus? status;
  final bool loaded;
  const _StatusPanel({required this.status, required this.loaded});

  static String _time(DateTime? t) => t == null
      ? '알 수 없음'
      : '${t.year}.${two(t.month)}.${two(t.day)} ${two(t.hour)}:${two(t.minute)}';

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const SizedBox.shrink();
    final s = status;
    if (s == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Text(
          '수집 상태 정보를 불러오지 못했어요. 달력 일정은 그대로 볼 수 있어요.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      );
    }
    final ok = s.collectionResult == 'SUCCESS';
    final resultText = switch (s.collectionResult) {
      'SUCCESS' => '정상',
      'PARTIAL' => '일부 출처 실패',
      'FAILED' => '수집 실패',
      _ => '상태 미상',
    };
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          leading: Icon(
            ok ? Icons.check_circle_outline : Icons.warning_amber_rounded,
            color: ok ? groupColor[EventGroup.announce] : AppColors.warn,
            size: 20,
          ),
          title: Text(
            '마지막 수집 ${_time(s.collectionFinishedAt)} · $resultText',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          subtitle: Text(
            s.calendarGenerated
                ? '달력 생성 ${_time(s.calendarGeneratedAt)} (한국 시각)'
                : '달력 생성 미완료',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          children: [
            for (final src in s.sources)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 56,
                      child: Text(
                        sourceName[src.source] ?? src.source,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Tag(
                      switch (src.result) {
                        'SUCCESS' => '성공',
                        'FAILED' => '실패',
                        'MISSING' => '기록 없음',
                        'SKIPPED' => '수집 제외',
                        _ => src.result,
                      },
                      fg: src.result == 'SUCCESS'
                          ? groupColor[EventGroup.announce]!
                          : AppColors.warn,
                      bg: src.result == 'SUCCESS'
                          ? const Color(0xFFE6F4F1)
                          : const Color(0xFFFFF3E0),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        src.announcements == null
                            ? ''
                            : '공고 ${src.announcements}건 · 일정 ${src.events ?? 0}건',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 4,
    children: [
      for (final e in groupName.entries)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: groupColor[e.key],
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              e.value,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
    ],
  );
}

/// 상단 보기 전환: 달력 / 공고 목록(같은 공고 데이터)
class _ViewTabs extends StatelessWidget implements PreferredSizeWidget {
  final bool listView;
  final ValueChanged<bool> onChange;
  const _ViewTabs({required this.listView, required this.onChange});

  @override
  Size get preferredSize => const Size.fromHeight(44);

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, IconData icon, bool selected, bool value) =>
        Expanded(
          child: Semantics(
            selected: selected,
            button: true,
            child: InkWell(
              onTap: () => onChange(value),
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected ? Colors.white : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: selected ? Colors.white : Colors.white60,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.white60,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Row(
          children: [
            tab('달력', Icons.calendar_month, !listView, false),
            tab('공고 목록', Icons.view_list, listView, true),
          ],
        ),
      ),
    );
  }
}
