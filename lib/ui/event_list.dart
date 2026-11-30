// 선택한 날짜의 공고 목록: 일정을 공고 단위로 묶어 카드 하나에 그날 일정들을 구분해 보여 준다.
// 기간 일정은 시작일·마감일에만 표시하고, 기간 중간 날짜의 일정은 '진행 중'으로 따로 접어 둔다.
// 월 단위 일정(입주 예정)은 '입주 예정' 묶음을 켰을 때 '이달의 입주 예정'에 보여 준다.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import 'brief_sheet.dart';
import 'common.dart';
import 'labels.dart';

class DayAnnouncementList extends StatelessWidget {
  final AppState app;
  final DateTime date;
  final List<CalEvent> keyEvents; // 그 날 시작·마감·하루 일정(필터 적용)
  final List<CalEvent> ongoing; // 그 날 기간 중인 일정(필터 적용)
  final List<CalEvent> monthEvents; // 그 달 월 단위 일정(필터 적용)
  final List<CalEvent> allEvents; // 그 달 전체 일정(주요 날짜 계산용)
  final bool hasMonthData;
  final ValueChanged<AnnSummary> onOpen;
  final VoidCallback? onResetFilter;

  const DayAnnouncementList({
    super.key,
    required this.app,
    required this.date,
    required this.keyEvents,
    required this.ongoing,
    required this.monthEvents,
    required this.allEvents,
    required this.hasMonthData,
    required this.onOpen,
    this.onResetFilter,
  });

  /// 공고별로 묶고, 가장 앞선 일정 묶음 → 공고명 순
  static List<(AnnSummary, List<CalEvent>)> byAnn(List<CalEvent> evs) {
    final m = <String, (AnnSummary, List<CalEvent>)>{};
    for (final e in evs) {
      (m[e.ann.key] ??= (e.ann, <CalEvent>[])).$2.add(e);
    }
    final list = m.values.toList();
    for (final (_, l) in list) {
      l.sort((a, b) {
        final g = groupOf(a.type).index.compareTo(groupOf(b.type).index);
        return g != 0 ? g : a.start.compareTo(b.start);
      });
    }
    int first((AnnSummary, List<CalEvent>) x) => groupOf(x.$2.first.type).index;
    list.sort((a, b) {
      final g = first(a).compareTo(first(b));
      return g != 0 ? g : a.$1.title.compareTo(b.$1.title);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final ymd = ymdOf(date);
    final groups = byAnn(keyEvents);
    final going = byAnn(ongoing);
    final months = byAnn(monthEvents);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 8,
            children: [
              Text(
                '${date.month}월 ${date.day}일 (${weekdayKo[date.weekday - 1]})',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              Text(
                '공고 ${groups.length}건${going.isEmpty ? '' : ' · 기간 진행 중 ${going.length}건'}',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ],
          ),
        ),
        if (groups.isNotEmpty)
          _FamilyCounts(anns: [for (final (a, _) in groups) a]),
        if (!hasMonthData)
          const EmptyNotice(
            icon: Icons.event_busy_outlined,
            text: '이 달의 일정 데이터가 없어요.',
          )
        else if (groups.isEmpty)
          EmptyNotice(
            icon: Icons.event_available_outlined,
            text: '이 날짜에 시작·마감하거나 발표되는 일정이 없어요.',
            action: onResetFilter == null
                ? null
                : TextButton(
                    onPressed: onResetFilter,
                    child: const Text('전체 보기로 돌아가기'),
                  ),
          )
        else
          for (final (ann, evs) in groups)
            AnnouncementDayCard(
              app: app,
              ann: ann,
              events: evs,
              ymd: ymd,
              allEvents: allEvents,
              onOpen: () => onOpen(ann),
            ),
        if (going.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(
                '기간이 진행 중인 공고 ${going.length}건',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              subtitle: const Text(
                '이 날짜가 접수·서류 기간 중간인 공고',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              children: [
                for (final (ann, evs) in going)
                  AnnouncementDayCard(
                    app: app,
                    ann: ann,
                    events: evs,
                    ymd: ymd,
                    allEvents: allEvents,
                    onOpen: () => onOpen(ann),
                  ),
              ],
            ),
          ),
        if (months.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              '이달의 입주 예정 (공고 ${months.length}건, 월 단위)',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ),
          for (final (ann, evs) in months)
            AnnouncementDayCard(
              app: app,
              ann: ann,
              events: evs,
              ymd: ymd,
              allEvents: allEvents,
              onOpen: () => onOpen(ann),
            ),
        ],
      ],
    );
  }
}

String periodText(CalEvent e) {
  if (e.isMonthPrecision) {
    final p = e.start.split('-');
    return '${p[0]}년 ${int.parse(p[1])}월(월 단위)';
  }
  final s =
      '${shortDate(e.start)}${e.startTime == null ? '' : ' ${e.startTime}'}';
  if (e.end == null) return s;
  return '$s ~ ${shortDate(e.end!)}${e.endTime == null ? '' : ' ${e.endTime}'}';
}

/// 기간 일정의 그날 역할을 이름에 붙인다: 접수류는 시작/마감, 그 밖은 시작/종료. 하루 일정은 그대로.
String roleLabel(CalEvent e, DayRole? role) {
  // '기타'는 세부 이름(예: 주택열람)을 일정 이름으로 쓴다
  final base = e.type == 'O' && e.subType.isNotEmpty
      ? e.subType
      : (typeName[e.type] ?? e.type);
  final closeWord = groupOf(e.type) == EventGroup.apply ? '마감' : '종료';
  return switch (role) {
    DayRole.start => '$base 시작',
    DayRole.end => '$base $closeWord',
    DayRole.ongoing => '$base 진행 중',
    _ => base,
  };
}

/// 공고 카드(그날 일정 묶음): 공고명·유형·지역·출처, 그날 일정들, 주요 날짜, 상세·원문·북마크
class AnnouncementDayCard extends StatelessWidget {
  final AppState app;
  final AnnSummary ann;
  final List<CalEvent> events;
  final String ymd;
  final List<CalEvent> allEvents;
  final VoidCallback onOpen;
  const AnnouncementDayCard({
    super.key,
    required this.app,
    required this.ann,
    required this.events,
    required this.ymd,
    required this.allEvents,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final entry = app.entries[ann.key];
    final region = entry?.region ?? ann.region;
    final winner =
        allEvents
            .where((e) => e.ann.key == ann.key && e.type == 'W')
            .map((e) => e.start)
            .toList()
          ..sort();
    final keyDates = [
      if (entry?.applyStart != null)
        entry!.applyEnd == null || entry.applyEnd == entry.applyStart
            ? '접수 ${shortDate(entry.applyStart!)}'
            : '접수 ${shortDate(entry.applyStart!)} ~ ${shortDate(entry.applyEnd!)}',
      if (winner.isNotEmpty) '발표 ${shortDate(winner.last)}',
    ];
    final ds = entry == null ? null : displayState(entry, app.today);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (ds != null) stateTag(ds),
                          SupplyBadge(ann.supplyType),
                          if (ann.status == 'CORRECTION') correctionTag,
                          if (ann.status == 'CANCELLED') cancelTag,
                        ],
                      ),
                    ),
                  ),
                  BookmarkButton(
                    app: app,
                    annKey: ann.key,
                    title: ann.title,
                    source: ann.source,
                    region: region,
                    supplyType: ann.supplyType,
                    detailUrl: entry?.detailUrl,
                  ),
                ],
              ),
              // 1) 공고명: 가장 굵고 진하게
              Padding(
                padding: const EdgeInsets.only(right: 10, top: 2),
                child: Text(
                  ann.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // 2) 지역 · 기관 · 출처(작은 보조 정보)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text.rich(
                  TextSpan(
                    children: [
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Icon(
                          Icons.place_outlined,
                          size: 15,
                          color: AppColors.muted,
                        ),
                      ),
                      TextSpan(
                        text: ' ${region ?? '지역 미확인'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF374151),
                        ),
                      ),
                      if (entry?.organization != null &&
                          entry!.organization != sourceName[ann.source])
                        TextSpan(text: '  ·  ${entry.organization!}'),
                      TextSpan(
                        text: '  ·  출처 ${sourceName[ann.source] ?? ann.source}',
                      ),
                    ],
                  ),
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
              const SizedBox(height: 10),
              // 3) 그날 일정: 종류 라벨(색) + 날짜(진하게)
              for (final e in events) _EventLine(event: e, ymd: ymd),
              // 4) 주요 날짜
              if (keyDates.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.event_outlined,
                      size: 16,
                      color: AppColors.text,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        keyDates.join('   ·   '),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(Icons.description_outlined, size: 17),
                    label: const Text('상세'),
                  ),
                  TextButton.icon(
                    onPressed: () => showBrief(context, app, ann),
                    icon: const Icon(Icons.summarize_outlined, size: 17),
                    label: const Text('간략'),
                  ),
                  if (entry?.detailUrl != null && entry!.detailUrl!.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(entry.detailUrl!),
                        webOnlyWindowName: '_blank',
                      ),
                      icon: const Icon(Icons.open_in_new, size: 17),
                      label: const Text('원문'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 일정 한 줄: 색이 있는 종류 라벨(흰 글자) + 진한 날짜 + 세부(단지·순위 지역)
/// 일정 한 줄: 왼쪽 종류 라벨(고정 폭) + 오른쪽에 날짜(진하게)와 세부(단지·순위 지역, 다음 줄).
/// 줄바꿈이 생겨도 날짜·세부가 같은 칸에서 시작하도록 맞춘다.
class _EventLine extends StatelessWidget {
  final CalEvent event;
  final String ymd;
  const _EventLine({required this.event, required this.ymd});
  @override
  Widget build(BuildContext context) {
    final g = groupOf(event.type);
    final role = event.isMonthPrecision ? null : event.roleOn(ymd);
    final label = roleLabel(event, role);
    final sub = [
      if (event.subType.isNotEmpty && event.type != 'O') event.subType,
      if (event.unverified) '원문 미확인',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: EventLabel(group: g, text: label, role: role),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    periodText(event),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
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

/// 일정 종류 라벨: 그날 역할에 따라 의미 있는 포인트를 준다(아이콘·글자도 함께 표시)
///   접수 마감 = 빨강(가장 급함) · 시작 = 진한 차콜 · 하루 일정(발표 등) = 진한 회색 · 기간 진행 중 = 옅은 회색
class EventLabel extends StatelessWidget {
  final EventGroup group;
  final String text;
  final DayRole? role;
  const EventLabel({
    super.key,
    required this.group,
    required this.text,
    this.role,
  });
  @override
  Widget build(BuildContext context) {
    final deadline = role == DayRole.end && group == EventGroup.apply;
    final (Color bg, Color fg) = deadline
        ? (const Color(0xFFB91C1C), Colors.white)
        : role == DayRole.start
        ? (const Color(0xFF111827), Colors.white)
        : role == DayRole.ongoing
        ? (const Color(0xFFE5E7EB), const Color(0xFF111827))
        : (const Color(0xFF4B5563), Colors.white);
    final icon = deadline
        ? Icons.alarm
        : role == DayRole.start
        ? Icons.play_arrow_rounded
        : groupIcon[group];
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 2, 7, 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class Tag extends StatelessWidget {
  final String text;
  final Color fg, bg;
  final Color? border; // 있으면 테두리 라벨
  const Tag(
    this.text, {
    super.key,
    required this.fg,
    required this.bg,
    this.border,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: bg,
      border: border == null ? null : Border.all(color: border!),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
    ),
  );
}

/// 선택한 날짜의 계열별 공고 수(많은 순)
class _FamilyCounts extends StatelessWidget {
  final List<AnnSummary> anns;
  const _FamilyCounts({required this.anns});
  @override
  Widget build(BuildContext context) {
    final m = <HousingFamily?, int>{};
    for (final a in anns) {
      final f = familyOf(a.supplyType);
      m[f] = (m[f] ?? 0) + 1;
    }
    final keys = m.keys.toList()..sort((a, b) => m[b]!.compareTo(m[a]!));
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 14,
          children: [
            for (final f in keys)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: f == null ? AppColors.muted : familyColor[f],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${f == null ? '기타' : familyName[f]} ${m[f]}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
