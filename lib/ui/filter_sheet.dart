// 필터 패널: 모바일은 바텀시트, 넓은 화면은 오른쪽 사이드 패널.
// 지역·주택 유형·출처·(달력) 일정 종류·상태·(달력) 지난 일정 표시. 결과 건수를 보며 고른 뒤 '결과 보기'로 적용한다.
import 'package:flutter/material.dart';

import '../data/filters.dart';
import 'common.dart';
import 'labels.dart';

enum FilterMode { calendar, explore }

Future<FilterSpec?> showFilterSheet(
  BuildContext context, {
  required FilterSpec initial,
  required FilterMode mode,
  required Map<String, int> regionCounts,
  required Map<String, int> supplyCounts,
  required int Function(FilterSpec) count,
}) {
  final body = _FilterPanel(
    initial: initial,
    mode: mode,
    regionCounts: regionCounts,
    supplyCounts: supplyCounts,
    count: count,
  );
  if (isWide(context)) {
    return showDialog<FilterSpec>(
      context: context,
      builder: (_) => Dialog(
        alignment: Alignment.centerRight,
        insetPadding: const EdgeInsets.fromLTRB(24, 16, 16, 16),
        backgroundColor: AppColors.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(width: 460, child: body),
      ),
    );
  }
  return showModalBottomSheet<FilterSpec>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.ivory,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (_) => FractionallySizedBox(heightFactor: 0.9, child: body),
  );
}

class _FilterPanel extends StatefulWidget {
  final FilterSpec initial;
  final FilterMode mode;
  final Map<String, int> regionCounts, supplyCounts;
  final int Function(FilterSpec) count;
  const _FilterPanel({
    required this.initial,
    required this.mode,
    required this.regionCounts,
    required this.supplyCounts,
    required this.count,
  });
  @override
  State<_FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<_FilterPanel> {
  late FilterSpec f = widget.initial;
  bool get cal => widget.mode == FilterMode.calendar;

  /// 데이터에 있는 공급유형(대분류별, 많은 순)
  List<String> _typesOf(HousingCategory c) {
    final list = [...(c == HousingCategory.rental ? rentalTypes : saleTypes)]
        .where((t) => (widget.supplyCounts[t] ?? 0) > 0)
        .toList();
    list.sort(
      (a, b) => widget.supplyCounts[b]!.compareTo(widget.supplyCounts[a]!),
    );
    return list;
  }

  List<String> get _allTypes => widget.supplyCounts.keys
      .where((t) => widget.supplyCounts[t]! > 0)
      .toList();

  /// 유형 집합 정리: 데이터의 모든 유형을 고르면 '전체'(빈 집합)로 저장
  Set<String> _norm(Set<String> s) =>
      _allTypes.every(s.contains) ? <String>{} : s;

  Set<String> get _selectedTypes =>
      f.supplyTypes.isEmpty ? _allTypes.toSet() : f.supplyTypes;

  /// 계열의 데이터에 있는 공급유형(많은 순)
  List<String> _typesOfFamily(HousingFamily fam) {
    final list = familyTypes[fam]!
        .where((t) => (widget.supplyCounts[t] ?? 0) > 0)
        .toList();
    list.sort(
      (a, b) => widget.supplyCounts[b]!.compareTo(widget.supplyCounts[a]!),
    );
    return list;
  }

  /// 묶음 선택 상태: true=전부, false=일부, null=없음(전체 보기 상태 포함)
  bool? _stateOf(List<String> types) => f.supplyTypes.isEmpty
      ? null
      : types.every(f.supplyTypes.contains)
      ? true
      : types.any(f.supplyTypes.contains)
      ? false
      : null;

  void _toggleCategory(HousingCategory c) => _toggleSet(_typesOf(c));

  /// 묶음(대분류·계열) 켜고 끄기: 전체 상태에서 누르면 그 묶음만 고른다
  void _toggleSet(List<String> types) {
    final sel = {..._selectedTypes};
    final onlyAll = f.supplyTypes.isEmpty;
    final allOn = !onlyAll && types.every(sel.contains);
    if (onlyAll) {
      setState(() => f = f.copyWith(supplyTypes: types.toSet()));
    } else if (allOn) {
      sel.removeAll(types);
      setState(() => f = f.copyWith(supplyTypes: _norm(sel)));
    } else {
      sel.addAll(types);
      setState(() => f = f.copyWith(supplyTypes: _norm(sel)));
    }
  }

  void _toggleType(String t) {
    final sel = f.supplyTypes.isEmpty ? <String>{} : {...f.supplyTypes};
    sel.contains(t) ? sel.remove(t) : sel.add(t);
    setState(() => f = f.copyWith(supplyTypes: _norm(sel)));
  }

  Set<T> _toggled<T>(Set<T> s, T v) =>
      s.contains(v) ? ({...s}..remove(v)) : {...s, v};

  @override
  Widget build(BuildContext context) {
    final n = widget.count(f);
    final regions = widget.regionCounts.keys.where(isSelectableRegion).toList()
      ..sort(
        (a, b) => widget.regionCounts[b]!.compareTo(widget.regionCounts[a]!),
      );
    final wideCount = widget.regionCounts.entries
        .where((e) => !isSelectableRegion(e.key) && isWideRegion(e.key))
        .fold<int>(0, (a, e) => a + e.value);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
          child: Row(
            children: [
              const Icon(Icons.tune, color: AppColors.navy),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  cal ? '캘린더 필터' : '공고 탐색 필터',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ),
              IconButton(
                tooltip: '닫기',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            children: [
              _Section(
                icon: Icons.place_outlined,
                title: '지역',
                trailing: f.regions.isEmpty
                    ? null
                    : TextButton(
                        onPressed: () =>
                            setState(() => f = f.copyWith(regions: {})),
                        child: const Text('지역 초기화'),
                      ),
                note:
                    '시·도 단위로 고를 수 있어요. 전국·여러 지역 공고($wideCount건)는 지역을 골라도 함께 보여 줘요.',
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: const Text('전체 지역'),
                      selected: f.regions.isEmpty,
                      onSelected: (_) =>
                          setState(() => f = f.copyWith(regions: {})),
                    ),
                    for (final r in regions)
                      FilterChip(
                        label: Text(
                          '${regionAliases.containsKey(r) ? '$r(광주·전남 표기 포함)' : r} ${widget.regionCounts[r]! + (regionAliases[r] ?? const []).fold<int>(0, (a, x) => a + (widget.regionCounts[x] ?? 0))}',
                        ),
                        selected: f.regions.contains(r),
                        onSelected: (_) => setState(
                          () => f = f.copyWith(regions: _toggled(f.regions, r)),
                        ),
                      ),
                  ],
                ),
              ),
              _Section(
                icon: Icons.home_work_outlined,
                title: '주택 유형',
                note: '임대·분양 → 계열(색) → 세부 유형 순서로 고를 수 있어요. 계열을 누르면 그 안의 유형을 한꺼번에 골라요.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        FilterChip(
                          label: const Text('전체'),
                          selected: f.supplyTypes.isEmpty,
                          onSelected: (_) =>
                              setState(() => f = f.copyWith(supplyTypes: {})),
                        ),
                        for (final c in [
                          HousingCategory.rental,
                          HousingCategory.sale,
                        ])
                          _CategoryChip(
                            category: c,
                            state: f.supplyTypes.isEmpty
                                ? null
                                : _typesOf(c).every(f.supplyTypes.contains)
                                ? true
                                : _typesOf(c).any(f.supplyTypes.contains)
                                ? false
                                : null,
                            onTap: () => _toggleCategory(c),
                          ),
                      ],
                    ),
                    for (final c in [
                      HousingCategory.rental,
                      HousingCategory.sale,
                    ]) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 4),
                        child: Row(
                          children: [
                            Icon(
                              categoryIcon[c],
                              size: 16,
                              color: AppColors.text,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              categoryName[c]!,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final fam in HousingFamily.values.where(
                        (x) =>
                            categoryOfFamily(x) == c &&
                            _typesOfFamily(x).isNotEmpty,
                      ))
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _FamilyChip(
                                family: fam,
                                state: _stateOf(_typesOfFamily(fam)),
                                onTap: () => _toggleSet(_typesOfFamily(fam)),
                              ),
                              // 계열에 유형이 하나뿐이면(행복주택) 계열 칩만 보여 준다
                              if (_typesOfFamily(fam).length > 1)
                                for (final t in _typesOfFamily(fam))
                                  FilterChip(
                                    label: Text(
                                      '${supplyTypeName[t] ?? t} ${widget.supplyCounts[t]}',
                                    ),
                                    selected: f.supplyTypes.contains(t),
                                    color: chipFill(familyColor[fam]!),
                                    side: BorderSide(
                                      color: f.supplyTypes.contains(t)
                                          ? familyColor[fam]!
                                          : const Color(0xFFD1D5DB),
                                    ),
                                    onSelected: (_) => _toggleType(t),
                                  ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              _Section(
                icon: Icons.account_balance_outlined,
                title: '공급 출처',
                note: '공고를 가져온 곳이에요(공급 기관과 다를 수 있어요).',
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: const Text('전체 출처'),
                      selected: f.sources.isEmpty,
                      onSelected: (_) =>
                          setState(() => f = f.copyWith(sources: {})),
                    ),
                    for (final s in const [
                      'LH',
                      'SH_PORTAL',
                      'MYHOME',
                      'APPLYHOME',
                    ])
                      FilterChip(
                        label: Text(sourceName[s]!),
                        selected: f.sources.contains(s),
                        onSelected: (_) => setState(
                          () => f = f.copyWith(sources: _toggled(f.sources, s)),
                        ),
                      ),
                  ],
                ),
              ),
              if (cal)
                _Section(
                  icon: Icons.event_note_outlined,
                  title: '일정 종류',
                  note: '기본은 청약 접수·당첨자 발표·서류 제출이에요. 계약·입주 예정은 켜면 보여요.',
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final g in groupName.keys)
                        FilterChip(
                          avatar: Icon(
                            groupIcon[g],
                            size: 16,
                            color: f.groups.contains(g)
                                ? Colors.white
                                : groupColor[g],
                          ),
                          label: Text(groupName[g]!),
                          selected: f.groups.contains(g),
                          color: chipFill(groupColor[g]!),
                          side: BorderSide(
                            color: f.groups.contains(g)
                                ? groupColor[g]!
                                : const Color(0xFFD1D5DB),
                          ),
                          showCheckmark: false,
                          onSelected: (_) => setState(
                            () => f = f.copyWith(groups: _toggled(f.groups, g)),
                          ),
                        ),
                    ],
                  ),
                ),
              _Section(
                icon: Icons.flag_outlined,
                title: '상태',
                note: '접수 단계(예정·중·종료)와 모집 절차(진행 중·종료)는 달라요. 접수가 끝나도 발표·계약이 남아 있으면 모집 진행 중이에요. 여러 개를 고르면 하나라도 맞는 공고를 보여 줘요.',
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: const Text('전체 상태'),
                      selected: f.statuses.isEmpty,
                      onSelected: (_) =>
                          setState(() => f = f.copyWith(statuses: {})),
                    ),
                    for (final s in statusOptions)
                      FilterChip(
                        label: Text(statusOptionName[s]!),
                        selected: f.statuses.contains(s),
                        onSelected: (_) => setState(
                          () =>
                              f = f.copyWith(statuses: _toggled(f.statuses, s)),
                        ),
                      ),
                  ],
                ),
              ),
              if (cal)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('지난 일정도 보기'),
                  subtitle: const Text('오늘 이전에 끝난 일정을 달력에 표시해요.'),
                  value: f.showPast,
                  onChanged: (v) => setState(() => f = f.copyWith(showPast: v)),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => setState(() => f = FilterSpec.all),
                icon: const Icon(Icons.restart_alt, size: 18),
                label: const Text('초기화'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(f),
                  child: Text('결과 보기 · 공고 $n건'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? note;
  final Widget child;
  final Widget? trailing;
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
    this.note,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: AppColors.navy),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 8),
            child: Text(
              note!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
          )
        else
          const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

/// 대분류 칩: true=하위 전부 선택, false=일부 선택, null=선택 안 함
class _CategoryChip extends StatelessWidget {
  final HousingCategory category;
  final bool? state;
  final VoidCallback onTap;
  const _CategoryChip({
    required this.category,
    required this.state,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => FilterChip(
    avatar: Icon(
      categoryIcon[category],
      size: 16,
      color: state != null ? Colors.white : AppColors.text,
    ),
    showCheckmark: false,
    label: Text(
      state == false
          ? '${categoryName[category]} (일부)'
          : categoryName[category]!,
    ),
    selected: state != null,
    color: chipFill(AppColors.text),
    side: BorderSide(
      color: state != null ? AppColors.text : const Color(0xFFD1D5DB),
    ),
    onSelected: (_) => onTap(),
  );
}

// ── 필터 요약(상단 칩·즐겨찾기 카드) ──
const _groupShort = {
  EventGroup.apply: '접수',
  EventGroup.announce: '발표',
  EventGroup.docs: '서류',
  EventGroup.contract: '계약',
  EventGroup.notice: '공고',
  EventGroup.other: '기타',
  EventGroup.moveIn: '입주',
};

String _few(List<String> xs, String unit) => xs.length <= 2
    ? xs.join('·')
    : '${xs.take(2).join('·')} 외 ${xs.length - 2}$unit';

String regionSummary(FilterSpec f) {
  if (f.regions.isEmpty) return '전체 지역';
  final xs = f.regions.toList()..sort();
  return _few([
    for (final r in xs)
      r.replaceAll(RegExp(r'(특별자치시|특별자치도|특별시|광역시|통합특별시)$'), ''),
  ], '곳');
}

/// [present]: 데이터에 있는 공급유형(대분류 '전체' 판단용)
String housingSummary(FilterSpec f, Set<String> present) {
  if (f.supplyTypes.isEmpty) return '전체 유형';
  final sel = f.supplyTypes;
  final parts = <String>[];
  for (final c in [HousingCategory.rental, HousingCategory.sale]) {
    final all = present.where(
      (t) => familyOf(t) != null && categoryOfFamily(familyOf(t)!) == c,
    );
    if (all.isNotEmpty && all.every(sel.contains)) {
      parts.add(categoryName[c]!);
      continue;
    }
    // 대분류 전체가 아니면 계열 전체 → 계열 이름, 나머지는 유형 이름
    for (final fam in HousingFamily.values.where(
      (x) => categoryOfFamily(x) == c,
    )) {
      final ft = familyTypes[fam]!.where(present.contains).toList();
      if (ft.isNotEmpty && ft.every(sel.contains)) {
        parts.add(familyName[fam]!);
      } else {
        parts.addAll([
          for (final t in ft)
            if (sel.contains(t)) supplyTypeName[t] ?? t,
        ]);
      }
    }
  }
  return _few(parts, '개');
}

String groupSummary(FilterSpec f) => [
  for (final g in groupName.keys)
    if (f.groups.contains(g)) _groupShort[g]!,
].join('·').ifEmpty('일정 종류 없음');

String sourceSummary(FilterSpec f) => f.sources.isEmpty
    ? '전체 출처'
    : _few([for (final s in f.sources) sourceName[s] ?? s], '곳');

extension on String {
  String ifEmpty(String v) => isEmpty ? v : this;
}

/// 계열 칩: 계열 색. true=하위 전부 선택, false=일부, null=선택 안 함
class _FamilyChip extends StatelessWidget {
  final HousingFamily family;
  final bool? state;
  final VoidCallback onTap;
  const _FamilyChip({
    required this.family,
    required this.state,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => FilterChip(
    avatar: Icon(
      Icons.circle,
      size: 12,
      color: state != null ? Colors.white : familyColor[family],
    ),
    showCheckmark: false,
    label: Text(
      state == false
          ? '${familyName[family]} (일부)'
          : '${familyName[family]} 전체',
      style: TextStyle(
        fontWeight: FontWeight.w800,
        color: state != null ? Colors.white : familyColor[family],
      ),
    ),
    selected: state != null,
    color: chipFill(familyColor[family]!),
    side: BorderSide(color: familyColor[family]!),
    onSelected: (_) => onTap(),
  );
}
