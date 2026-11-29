// 캘린더(첫 화면): 현재 필터(즐겨찾기 이름) · 필터 요약 · 월간 달력 · 선택한 날짜의 공고 목록.
// 기본: 전체 지역·유형·출처, 청약 접수·당첨자 발표·서류 제출만, 오늘 이전에 끝난 일정 숨김.
// 마지막으로 쓴 즐겨찾기가 있으면 그 조건으로 시작한다(AppState.init).
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import 'common.dart';
import 'detail_sheet.dart';
import 'event_list.dart';
import 'filter_sheet.dart';
import 'labels.dart';
import 'month_calendar.dart';

class CalendarPage extends StatefulWidget {
  final AppState app;
  final DateTime today;
  final VoidCallback onManageFavorites;
  const CalendarPage({
    super.key,
    required this.app,
    required this.today,
    required this.onManageFavorites,
  });

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  AppState get app => widget.app;
  late DateTime month = DateTime(widget.today.year, widget.today.month);
  late DateTime selected = widget.today;
  MonthData? data;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = await app.repo.month(ymOf(month));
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
    final t = widget.today;
    selected = (month.year == t.year && month.month == t.month) ? t : month;
    _load();
  }

  void _goToday() {
    month = DateTime(widget.today.year, widget.today.month);
    selected = widget.today;
    _load();
  }

  Map<String, int> _counts(String? Function(ListEntry) k) {
    final m = <String, int>{};
    for (final e in app.entries.values) {
      final v = k(e);
      if (v != null) m[v] = (m[v] ?? 0) + 1;
    }
    return m;
  }

  Future<void> _openFilter() async {
    final r = await showFilterSheet(
      context,
      initial: app.calendarFilter,
      mode: FilterMode.calendar,
      regionCounts: _counts((e) => e.region ?? '(미확인)'),
      supplyCounts: _counts((e) => e.supplyType),
      count: (f) => app.entries.values
          .where((e) => e.state != 'ARCHIVED' && f.matchesEntry(e, app.today))
          .length,
    );
    if (r != null) app.setCalendarFilter(r);
  }

  Future<void> _save() async {
    final same = app.sameAs(app.calendarFilter);
    final messenger = ScaffoldMessenger.of(context);
    if (same != null) {
      messenger.showSnackBar(
        SnackBar(content: Text('같은 조건이 이미 "${same.name}"(으)로 저장돼 있어요.')),
      );
      return;
    }
    final present = _counts((e) => e.supplyType).keys.toSet();
    final f = app.calendarFilter;
    final suggestion = [
      if (f.regions.isNotEmpty) regionSummary(f),
      if (f.supplyTypes.isNotEmpty) housingSummary(f, present),
    ].join(' ');
    final active = app.activeFavorite;
    final result = await showDialog<(String, bool)>(
      context: context,
      builder: (_) => _SaveDialog(
        suggestion: suggestion.isEmpty ? '내 관심 조건' : suggestion,
        updateTarget: app.modified ? active?.name : null,
      ),
    );
    if (result == null) return;
    final (name, update) = result;
    if (update) {
      app.updateActiveFavorite();
      messenger.showSnackBar(
        SnackBar(content: Text('"${active!.name}"을(를) 현재 조건으로 바꿨어요.')),
      );
      return;
    }
    final r = app.saveCurrent(name);
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (r) {
          SaveResult.saved =>
            '"${name.trim()}" 즐겨찾기로 저장했어요. 다음 접속 때 이 조건으로 시작해요.',
          SaveResult.duplicateName => '같은 이름의 즐겨찾기가 있어요. 다른 이름을 써 주세요.',
          SaveResult.duplicateSpec => '같은 조건이 이미 저장돼 있어요.',
          SaveResult.emptyName => '이름을 입력해 주세요.',
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final wide = isWide(context);
    final today = app.today;
    final f = app.calendarFilter;
    final events = [
      for (final e in data?.events ?? const <CalEvent>[])
        if (f.matchesEvent(e, app.entries[e.ann.key], today)) e,
    ];
    // 날짜별 고유 공고 수(시작·마감·하루 일정이 있는 공고) + 임대·분양 표시
    final perDay = <int, Map<String, AnnSummary>>{};
    final dim = DateTime(month.year, month.month + 1, 0).day;
    for (final e in events.where((e) => !e.isMonthPrecision)) {
      for (var d = 1; d <= dim; d++) {
        final r = e.roleOn(ymdOf(DateTime(month.year, month.month, d)));
        if (r != null && r != DayRole.ongoing) {
          (perDay[d] ??= {})[e.ann.key] = e.ann;
        }
      }
    }
    final marks = {
      for (final MapEntry(key: d, value: anns) in perDay.entries)
        d: DayMark(anns.length, {
          for (final a in anns.values)
            familyOf(a.supplyType): anns.values
                .where((x) => familyOf(x.supplyType) == familyOf(a.supplyType))
                .length,
        }),
    };
    final sel = ymdOf(selected);
    final keyEvents = [
      for (final e in events)
        if (!e.isMonthPrecision &&
            e.roleOn(sel) != null &&
            e.roleOn(sel) != DayRole.ongoing)
          e,
    ];
    final ongoing = [
      for (final e in events)
        if (!e.isMonthPrecision && e.roleOn(sel) == DayRole.ongoing) e,
    ];
    final monthEvents = [
      for (final e in events)
        if (e.isMonthPrecision) e,
    ];
    final monthAnnCount = {for (final e in events) e.ann.key}.length;

    final header = _FilterHeader(
      app: app,
      present: _counts((e) => e.supplyType).keys.toSet(),
      onFilter: _openFilter,
      onSave: _save,
      onManage: widget.onManageFavorites,
    );
    final calendar = Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MonthHeader(
              month: month,
              annCount: data == null ? null : monthAnnCount,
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
              today: widget.today,
              marks: marks,
              onSelect: (d) => setState(() => selected = d),
            ),
            const SizedBox(height: 8),
            const _Legend(),
          ],
        ),
      ),
    );
    final list = DayAnnouncementList(
      app: app,
      date: selected,
      keyEvents: keyEvents,
      ongoing: ongoing,
      monthEvents: monthEvents,
      allEvents: data?.events ?? const [],
      hasMonthData: data != null || loading,
      onOpen: (a) => showDetail(context, app.repo, a, app: app),
      onResetFilter: app.isAll ? null : app.showAll,
    );

    if (wide) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      children: [header, const SizedBox(height: 12), calendar],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: list,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        header,
        const SizedBox(height: 10),
        calendar,
        const SizedBox(height: 16),
        list,
      ],
    );
  }
}

/// 현재 필터 이름 + 요약 칩 + 필터·즐겨찾기 버튼
class _FilterHeader extends StatelessWidget {
  final AppState app;
  final Set<String> present;
  final VoidCallback onFilter, onSave, onManage;
  const _FilterHeader({
    required this.app,
    required this.present,
    required this.onFilter,
    required this.onSave,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final f = app.calendarFilter;
    final fav = app.activeFavorite;
    final saved = app.sameAs(f) != null;
    Widget chip(IconData icon, String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD1D5DB)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.navy),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
    // 카드로 감싸지 않고 아래 구분선만 둔다(정보가 먼저 보이게)
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 0, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  fav != null ? Icons.star_rounded : Icons.layers_outlined,
                  color: fav != null ? const Color(0xFFD9A400) : AppColors.navy,
                  size: 22,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    app.filterTitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: saved ? '저장된 조건이에요' : '현재 조건을 즐겨찾기로 저장',
                  onPressed: onSave,
                  icon: Icon(
                    saved ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: saved ? const Color(0xFFD9A400) : AppColors.navy,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: '즐겨찾기 선택',
                  icon: const Icon(
                    Icons.bookmarks_outlined,
                    color: AppColors.navy,
                  ),
                  onSelected: (v) => switch (v) {
                    '__all' => app.showAll(),
                    '__manage' => onManage(),
                    _ => app.applyFavorite(v),
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: '__all',
                      child: Row(
                        children: [
                          const Icon(Icons.layers_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            '전체 보기',
                            style: TextStyle(
                              fontWeight: app.isAll
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (app.favorites.isNotEmpty) const PopupMenuDivider(),
                    for (final s in app.favorites)
                      PopupMenuItem(
                        value: s.id,
                        child: Row(
                          children: [
                            Icon(
                              s.id == app.activeFavoriteId
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 18,
                              color: const Color(0xFFD9A400),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                s.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: '__manage',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('즐겨찾기 관리'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            // 조건 요약: 한 줄(넘치면 가로로 밀어 보기) — 줄바꿈으로 흩어지지 않게
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 6,
                children: [
                  chip(Icons.place_outlined, regionSummary(f)),
                  chip(Icons.home_work_outlined, housingSummary(f, present)),
                  if (f.sources.isNotEmpty)
                    chip(Icons.account_balance_outlined, sourceSummary(f)),
                  chip(Icons.event_note_outlined, groupSummary(f)),
                  if (f.statuses.isNotEmpty)
                    chip(
                      Icons.flag_outlined,
                      f.statuses.map((s) => statusOptionName[s]!).join('·'),
                    ),
                  if (!f.showPast) chip(Icons.history_toggle_off, '지난 일정 숨김'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: onFilter,
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('필터'),
                ),
                const SizedBox(width: 8),
                if (!app.isAll)
                  OutlinedButton.icon(
                    onPressed: app.showAll,
                    icon: const Icon(Icons.layers_outlined, size: 18),
                    label: const Text('전체 보기'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveDialog extends StatefulWidget {
  final String suggestion;
  final String? updateTarget; // 적용 중인 즐겨찾기를 바꿨다면 그 이름
  const _SaveDialog({required this.suggestion, this.updateTarget});
  @override
  State<_SaveDialog> createState() => _SaveDialogState();
}

class _SaveDialogState extends State<_SaveDialog> {
  late final ctrl = TextEditingController(text: widget.suggestion);
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('즐겨찾기로 저장'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '지금 고른 지역·유형·일정 조건을 이름과 함께 저장해요. 이 브라우저에만 저장돼요.',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(
            labelText: '이름',
            hintText: '예: 서울 임대주택',
          ),
          onSubmitted: (v) => Navigator.of(context).pop((v, false)),
        ),
        if (widget.updateTarget != null)
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(('', true)),
            icon: const Icon(Icons.sync, size: 18),
            label: Text('"${widget.updateTarget}"을(를) 현재 조건으로 바꾸기'),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('취소'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop((ctrl.text, false)),
        child: const Text('새로 저장'),
      ),
    ],
  );
}

class _MonthHeader extends StatelessWidget {
  final DateTime month;
  final int? annCount;
  final VoidCallback onPrev, onNext, onToday;
  const _MonthHeader({
    required this.month,
    required this.annCount,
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
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left),
        ),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${month.year}년 ${month.month}월',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                if (annCount != null)
                  Text(
                    '조건에 맞는 공고 $annCount건',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: '다음 달',
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right),
        ),
        const Spacer(),
        OutlinedButton(onPressed: onToday, child: const Text('오늘')),
      ],
    ),
  );
}

/// 범례: 임대(열쇠)·분양(건물) 아래 어떤 계열이 묶이는지 색 점과 함께 보여 준다
class _Legend extends StatelessWidget {
  const _Legend();
  @override
  Widget build(BuildContext context) {
    Widget row(HousingCategory c) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Row(
              children: [
                Icon(categoryIcon[c], size: 16, color: AppColors.text),
                const SizedBox(width: 4),
                Text(
                  c == HousingCategory.rental ? '임대' : '분양',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final f in HousingFamily.values.where(
                  (x) => categoryOfFamily(x) == c,
                ))
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: familyColor[f],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        familyName[f]!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [row(HousingCategory.rental), row(HousingCategory.sale)],
      ),
    );
  }
}
