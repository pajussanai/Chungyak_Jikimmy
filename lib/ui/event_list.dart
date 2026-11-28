// 선택한 날짜의 일정 목록. 일정 묶음(접수→발표→서류→계약→공고) 순, 같은 묶음은 제목 순.
// 월 단위 일정(입주 예정)은 날짜와 별도로 '이달의 입주 예정'에 보여 준다.
import 'package:flutter/material.dart';

import '../data/models.dart';
import 'labels.dart';

int _byGroupTitle(CalEvent a, CalEvent b) {
  final g = groupOf(a.type).index.compareTo(groupOf(b.type).index);
  return g != 0 ? g : a.ann.title.compareTo(b.ann.title);
}

class EventList extends StatelessWidget {
  final DateTime date;
  final List<CalEvent> keyEvents; // 그 날 시작·마감·하루 일정
  final List<CalEvent> ongoing; // 그 날 기간 중인 일정
  final List<CalEvent> monthEvents;
  final bool hasMonthData;
  final ValueChanged<CalEvent> onOpen;

  const EventList({
    super.key,
    required this.date,
    required this.keyEvents,
    required this.ongoing,
    required this.monthEvents,
    required this.hasMonthData,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final ymd = ymdOf(date);
    final sorted = [...keyEvents]..sort(_byGroupTitle);
    final going = [...ongoing]..sort(_byGroupTitle);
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
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              Text(
                '시작·마감 ${sorted.length}건 · 진행 중 ${going.length}건',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ],
          ),
        ),
        if (!hasMonthData)
          const _Empty('이 달의 일정 데이터가 없어요.')
        else if (sorted.isEmpty)
          const _Empty('이 날짜에 시작하거나 마감하는 일정이 없어요.')
        else
          for (final e in sorted)
            EventCard(event: e, role: e.roleOn(ymd), onTap: () => onOpen(e)),
        if (going.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(
                '진행 중인 일정 ${going.length}건',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              subtitle: const Text(
                '이 날짜에 기간이 걸쳐 있는 일정',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              children: [
                for (final e in going)
                  EventCard(
                    event: e,
                    role: DayRole.ongoing,
                    onTap: () => onOpen(e),
                  ),
              ],
            ),
          ),
        if (monthEvents.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              '이달의 입주 예정 (${monthEvents.length}건, 월 단위)',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ),
          for (final e in monthEvents)
            EventCard(event: e, onTap: () => onOpen(e)),
        ],
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppColors.muted),
    ),
  );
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

class EventCard extends StatelessWidget {
  final CalEvent event;
  final DayRole? role;
  final VoidCallback onTap;
  const EventCard({
    super.key,
    required this.event,
    this.role,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final g = groupOf(event.type);
    final color = groupColor[g]!;
    final label = roleLabel(event, role);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.line),
      ),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(10),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            event.subType.isEmpty || event.type == 'O'
                                ? label
                                : '$label · ${event.subType}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                          Tag(
                            sourceName[event.ann.source] ?? event.ann.source,
                            fg: AppColors.navy,
                            bg: AppColors.navySoft,
                          ),
                          if (event.unverified)
                            const Tag(
                              '원문 미확인',
                              fg: AppColors.warn,
                              bg: Color(0xFFFFF3E0),
                            ),
                          if (event.origin == 'M')
                            const Tag(
                              '수동 입력',
                              fg: AppColors.muted,
                              bg: Color(0xFFF1F1F1),
                            ),
                          if (event.ann.status == 'CORRECTION')
                            const Tag(
                              '정정',
                              fg: AppColors.sunday,
                              bg: Color(0xFFFDECEA),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        event.ann.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          periodText(event),
                          if (event.ann.region != null) event.ann.region!,
                          if (event.ann.supplyType != null)
                            supplyTypeName[event.ann.supplyType] ??
                                event.ann.supplyType!,
                        ].join('  ·  '),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  final String text;
  final Color fg, bg;
  const Tag(this.text, {super.key, required this.fg, required this.bg});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
    ),
  );
}
