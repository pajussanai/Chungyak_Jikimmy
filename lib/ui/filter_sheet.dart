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

/// 필터 패널: 모든 항목을 체크박스로 표시한다(선택 = 체크 하나로만 표현, 의미 색 없음).
/// 주택 유형은 임대·분양 → 계열 → 세부 유형 트리(계열은 접고 펼 수 있음), 나머지는 칸이 맞춰진 목록.
class _FilterPanelState extends State<_FilterPanel> {
  late FilterSpec f = widget.initial;
  final open = <HousingFamily>{}; // 펼친 계열
  bool get cal => widget.mode == FilterMode.calendar;

  @override
  void initState() {
    super.initState();
    // 일부만 고른 계열은 펼쳐서 보여 준다
    for (final fam in HousingFamily.values) {
      if (_stateOf(_typesOfFamily(fam)) == null) open.add(fam);
    }
  }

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

  List<String> _typesOfCategory(HousingCategory c) => [
    for (final fam in HousingFamily.values)
      if (categoryOfFamily(fam) == c) ..._typesOfFamily(fam),
  ];

  List<String> get _allTypes => widget.supplyCounts.keys
      .where((t) => widget.supplyCounts[t]! > 0)
      .toList();

  /// 지금 체크된 유형(빈 집합 = 전체이므로 모든 유형이 체크된 것으로 본다)
  Set<String> get _checked => f.supplyTypes.isEmpty
      ? _allTypes.toSet()
      : (f.supplyTypes.difference({noneSelected}));

  /// 체크된 유형을 저장 형태로: 전부 = 전체(빈 집합), 하나도 없음 = 선택 없음
  Set<String> _store(Set<String> s) {
    if (_allTypes.every(s.contains)) return <String>{};
    if (s.isEmpty) return {noneSelected};
    return s;
  }

  /// 묶음 체크 상태: true=전부, null=일부(중간 체크), false=없음
  bool? _stateOf(List<String> types) {
    if (types.isEmpty) return false;
    final n = types.where(_checked.contains).length;
    return n == 0 ? false : (n == types.length ? true : null);
  }

  /// 묶음 누르기: 전부 체크돼 있으면 해제, 아니면(없음·일부) 전부 체크
  void _toggleSet(List<String> types) {
    final sel = {..._checked};
    if (_stateOf(types) == true) {
      sel.removeAll(types);
    } else {
      sel.addAll(types);
    }
    setState(() => f = f.copyWith(supplyTypes: _store(sel)));
  }

  void _toggleType(String t) {
    final sel = {..._checked};
    sel.contains(t) ? sel.remove(t) : sel.add(t);
    setState(() => f = f.copyWith(supplyTypes: _store(sel)));
  }

  /// '전체 유형' 누르기: 전부 체크돼 있으면 모두 해제, 아니면 전부 체크
  void _toggleAllTypes() => setState(
    () => f = f.copyWith(
      supplyTypes: _stateOf(_allTypes) == true ? {noneSelected} : <String>{},
    ),
  );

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
    int regionCount(String r) =>
        widget.regionCounts[r]! +
        (regionAliases[r] ?? const []).fold<int>(
          0,
          (a, x) => a + (widget.regionCounts[x] ?? 0),
        );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
          child: Row(
            children: [
              const Icon(Icons.tune, color: AppColors.text),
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
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              // ── 지역 ──
              _Section(
                title: '지역',
                note:
                    '전국·여러 지역 공고($wideCount건)는 지역을 골라도 함께 보여 줘요. * 광주·전남 표기 공고 포함.',
                child: Column(
                  children: [
                    _CheckRow(
                      label: '전체 지역',
                      value: f.regions.isEmpty,
                      bold: true,
                      onTap: () => setState(() => f = f.copyWith(regions: {})),
                    ),
                    _Grid(
                      minItemWidth: 165,
                      children: [
                        for (final r in regions)
                          _CheckRow(
                            label: regionAliases.containsKey(r) ? '$r*' : r,
                            count: regionCount(r),
                            value: f.regions.contains(r),
                            onTap: () => setState(
                              () => f = f.copyWith(
                                regions: _toggled(f.regions, r),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              // ── 주택 유형(트리) ──
              _Section(
                title: '주택 유형',
                note: '임대·분양 → 계열 → 세부 유형 순서예요. 계열 오른쪽 화살표로 세부 유형을 펼쳐요.',
                child: Column(
                  children: [
                    _CheckRow(
                      label: '전체 유형',
                      value: _stateOf(_allTypes),
                      bold: true,
                      onTap: _toggleAllTypes,
                    ),
                    for (final c in [
                      HousingCategory.rental,
                      HousingCategory.sale,
                    ]) ...[
                      _CheckRow(
                        icon: categoryIcon[c],
                        label: categoryName[c]!,
                        count: _typesOfCategory(
                          c,
                        ).fold<int>(0, (a, t) => a + widget.supplyCounts[t]!),
                        value: _stateOf(_typesOfCategory(c)),
                        bold: true,
                        onTap: () => _toggleSet(_typesOfCategory(c)),
                      ),
                      for (final fam in HousingFamily.values.where(
                        (x) =>
                            categoryOfFamily(x) == c &&
                            _typesOfFamily(x).isNotEmpty,
                      )) ...[
                        _CheckRow(
                          indent: 1,
                          dot: familyColor[fam],
                          label: familyName[fam]!,
                          count: _typesOfFamily(
                            fam,
                          ).fold<int>(0, (a, t) => a + widget.supplyCounts[t]!),
                          value: _stateOf(_typesOfFamily(fam)),
                          onTap: () => _toggleSet(_typesOfFamily(fam)),
                          // 유형이 둘 이상인 계열만 펼치기
                          expanded: _typesOfFamily(fam).length > 1
                              ? open.contains(fam)
                              : null,
                          onExpand: () => setState(
                            () => open.contains(fam)
                                ? open.remove(fam)
                                : open.add(fam),
                          ),
                        ),
                        if (open.contains(fam) &&
                            _typesOfFamily(fam).length > 1)
                          for (final t in _typesOfFamily(fam))
                            _CheckRow(
                              indent: 2,
                              label: supplyTypeName[t] ?? t,
                              count: widget.supplyCounts[t],
                              value: _checked.contains(t),
                              onTap: () => _toggleType(t),
                            ),
                      ],
                    ],
                  ],
                ),
              ),
              // ── 공급 출처 ──
              _Section(
                title: '공급 출처',
                note: '공고를 가져온 곳이에요(공급 기관과 다를 수 있어요).',
                child: Column(
                  children: [
                    _CheckRow(
                      label: '전체 출처',
                      value: f.sources.isEmpty,
                      bold: true,
                      onTap: () => setState(() => f = f.copyWith(sources: {})),
                    ),
                    _Grid(
                      minItemWidth: 165,
                      children: [
                        for (final s in const [
                          'LH',
                          'SH_PORTAL',
                          'MYHOME',
                          'APPLYHOME',
                        ])
                          _CheckRow(
                            label: sourceName[s]!,
                            value: f.sources.contains(s),
                            onTap: () => setState(
                              () => f = f.copyWith(
                                sources: _toggled(f.sources, s),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              // ── 일정 종류(달력) ──
              if (cal)
                _Section(
                  title: '일정 종류',
                  note: '기본은 청약 접수·당첨자 발표·서류 제출이에요.',
                  child: _Grid(
                    minItemWidth: 165,
                    children: [
                      for (final g in groupName.keys)
                        _CheckRow(
                          icon: groupIcon[g],
                          label: groupName[g]!,
                          value: f.groups.contains(g),
                          onTap: () => setState(
                            () => f = f.copyWith(groups: _toggled(f.groups, g)),
                          ),
                        ),
                    ],
                  ),
                ),
              // ── 상태 ──
              _Section(
                title: '상태',
                note: '접수 단계(예정·중·마감)와 모집 절차(진행 중·종료)는 달라요. 여러 개를 고르면 하나라도 맞는 공고를 보여 줘요.',
                child: Column(
                  children: [
                    _CheckRow(
                      label: '전체 상태',
                      value: f.statuses.isEmpty,
                      bold: true,
                      onTap: () => setState(() => f = f.copyWith(statuses: {})),
                    ),
                    _Grid(
                      minItemWidth: 165,
                      children: [
                        for (final s in statusOptions)
                          _CheckRow(
                            label: statusOptionName[s]!,
                            value: f.statuses.contains(s),
                            onTap: () => setState(
                              () => f = f.copyWith(
                                statuses: _toggled(f.statuses, s),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (cal)
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: const Text(
                    '지난 일정 표시',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('끄면 오늘 이전에 끝난 일정을 숨겨요.'),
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
                  child: Text(n == 0 ? '결과 없음 · 조건을 줄여 보세요' : '결과 보기 · 공고 $n건'),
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
  final String title;
  final String? note;
  final Widget child;
  const _Section({required this.title, required this.child, this.note});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
            child: Text(
              note!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
          ),
        child,
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Divider(height: 1),
        ),
      ],
    ),
  );
}

/// 칸이 맞춰진 목록: 폭에 따라 1~3열, 항목 폭을 같게 해 들쭉날쭉한 줄바꿈을 없앤다
class _Grid extends StatelessWidget {
  final double minItemWidth;
  final List<Widget> children;
  const _Grid({required this.minItemWidth, required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = (c.maxWidth / minItemWidth).floor().clamp(1, 3);
      final w = c.maxWidth / cols;
      return Wrap(
        children: [for (final ch in children) SizedBox(width: w, child: ch)],
      );
    },
  );
}

/// 체크 한 줄: 체크박스(체크·빈칸 두 가지, 일부 선택은 빈칸) · 아이콘/색 점 · 이름 · 건수 · (계열) 펼치기
class _CheckRow extends StatelessWidget {
  final String label;
  final bool? value; // null = 일부 선택(빈칸으로 표시, 누르면 전부 선택)
  final VoidCallback onTap;
  final int? count;
  final int indent;
  final IconData? icon;
  final Color? dot; // 계열 표시 점(선택 색 아님)
  final bool bold;
  final bool? expanded; // null = 펼치기 없음
  final VoidCallback? onExpand;
  const _CheckRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.count,
    this.indent = 0,
    this.icon,
    this.dot,
    this.bold = false,
    this.expanded,
    this.onExpand,
  });
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(6),
    child: SizedBox(
      height: 44,
      child: Row(
        children: [
          SizedBox(width: 24.0 * indent),
          Checkbox(
            value: value ?? false, // 일부 선택도 빈칸으로(체크·빈칸 두 가지만)
            tristate: false,
            onChanged: (_) => onTap(),
            visualDensity: VisualDensity.compact,
          ),
          if (icon != null) ...[
            Icon(icon, size: 17, color: AppColors.text),
            const SizedBox(width: 6),
          ],
          if (dot != null) ...[
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
          ],
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: bold || indent == 1
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: AppColors.text,
              ),
            ),
          ),
          if (count != null)
            Padding(
              padding: const EdgeInsets.only(left: 6, right: 8),
              child: Text(
                '$count',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ),
          if (expanded != null)
            IconButton(
              tooltip: expanded! ? '접기' : '세부 유형 펼치기',
              visualDensity: VisualDensity.compact,
              onPressed: onExpand,
              icon: Icon(
                expanded! ? Icons.expand_less : Icons.expand_more,
                color: AppColors.text,
              ),
            )
          else if (indent == 1)
            const SizedBox(width: 40),
        ],
      ),
    ),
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
  if (f.supplyTypes.every((t) => t == noneSelected)) return '유형 선택 없음';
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
