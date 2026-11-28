// 월간 달력(직접 구현). 일정이 있는 날짜에는 일정 묶음 색 점과 건수를 표시한다.
// 월 단위 일정(입주 예정 등)은 특정 날짜에 표시하지 않는다.
import 'package:flutter/material.dart';

import '../data/models.dart';
import 'labels.dart';

class MonthCalendar extends StatelessWidget {
  final DateTime month; // 그 달 1일
  final DateTime selected;
  final DateTime today;
  final MonthData? data;
  final ValueChanged<DateTime> onSelect;

  const MonthCalendar({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.data,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday % 7; // 일요일 시작
    final cells = lead + daysInMonth;
    final rows = (cells / 7).ceil();
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    ['일', '월', '화', '수', '목', '금', '토'][i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: i == 0
                          ? AppColors.sunday
                          : (i == 6 ? AppColors.saturday : AppColors.muted),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Divider(height: 1, color: AppColors.line),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: () {
                    final day = r * 7 + c - lead + 1;
                    if (day < 1 || day > daysInMonth) {
                      return const SizedBox(height: 64);
                    }
                    return _DayCell(
                      date: DateTime(month.year, month.month, day),
                      weekdayIndex: c,
                      isToday:
                          today.year == month.year &&
                          today.month == month.month &&
                          today.day == day,
                      isSelected:
                          selected.year == month.year &&
                          selected.month == month.month &&
                          selected.day == day,
                      // 시작·마감·하루 일정만 표시(기간 중간 날짜는 표시하지 않음)
                      events:
                          data?.keyEventsOn(
                            ymdOf(DateTime(month.year, month.month, day)),
                          ) ??
                          const [],
                      onTap: onSelect,
                    );
                  }(),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime date;
  final int weekdayIndex;
  final bool isToday, isSelected;
  final List<CalEvent> events;
  final ValueChanged<DateTime> onTap;

  const _DayCell({
    required this.date,
    required this.weekdayIndex,
    required this.isToday,
    required this.isSelected,
    required this.events,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final groups = <EventGroup>{
      for (final e in events) groupOf(e.type),
    }.toList()..sort((a, b) => a.index.compareTo(b.index));
    final dayColor = isSelected
        ? Colors.white
        : weekdayIndex == 0
        ? AppColors.sunday
        : (weekdayIndex == 6 ? AppColors.saturday : AppColors.text);
    return Semantics(
      button: true,
      label:
          '${date.month}월 ${date.day}일, 일정 ${events.length}건${isToday ? ', 오늘' : ''}',
      child: InkWell(
        onTap: () => onTap(date),
        child: Container(
          height: 64,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.navy
                : (events.isNotEmpty ? Colors.white : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isToday
                  ? AppColors.navy
                  : (events.isNotEmpty ? AppColors.line : Colors.transparent),
              width: isToday ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          // 좁은 화면(휴대폰)에서도 칸을 넘치지 않도록 내용 전체를 칸 크기에 맞춰 줄인다
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                    color: dayColor,
                  ),
                ),
                const SizedBox(height: 6),
                if (events.isNotEmpty) ...[
                  Wrap(
                    spacing: 3,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final g in groups.take(4))
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : groupColor[g],
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${events.length}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected ? Colors.white70 : AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
