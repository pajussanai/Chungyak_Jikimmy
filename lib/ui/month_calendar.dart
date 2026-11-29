// 월간 달력(직접 구현). 날짜 칸에는 그날 일정이 있는 고유 공고 수와 임대·분양 표시만 둔다(일정 글자는 쌓지 않음).
// 같은 공고의 1순위·2순위·특별공급 등 여러 일정은 공고 하나로 센다. 월 단위 일정(입주 예정)은 칸에 표시하지 않는다.
import 'package:flutter/material.dart';

import 'labels.dart';

/// 날짜 칸 표시: 고유 공고 수와 계열별 공고 수
class DayMark {
  final int count;
  final Map<HousingFamily?, int> families; // null = 미분류
  const DayMark(this.count, this.families);

  /// 공고가 많은 계열 순
  List<HousingFamily?> get ordered =>
      (families.keys.toList()
        ..sort((a, b) => families[b]!.compareTo(families[a]!)));
}

class MonthCalendar extends StatelessWidget {
  final DateTime month; // 그 달 1일
  final DateTime selected;
  final DateTime today;
  final Map<int, DayMark> marks; // 일 → 표시
  final ValueChanged<DateTime> onSelect;

  const MonthCalendar({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.marks,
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
                      return const SizedBox(height: 60);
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
                      isPast: DateTime(
                        month.year,
                        month.month,
                        day,
                      ).isBefore(today),
                      mark: marks[day],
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
  final bool isToday, isSelected, isPast;
  final DayMark? mark;
  final ValueChanged<DateTime> onTap;

  const _DayCell({
    required this.date,
    required this.weekdayIndex,
    required this.isToday,
    required this.isSelected,
    required this.isPast,
    this.mark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final m = mark;
    final has = m != null && m.count > 0;
    // 날짜 숫자: 오늘은 블루 원 안의 흰 숫자, 지난 날짜는 회색(흐리게 하지 않고 색만 낮춤)
    final dayColor = isToday
        ? Colors.white
        : isPast
        ? const Color(0xFF6B7280)
        : weekdayIndex == 0
        ? AppColors.sunday
        : (weekdayIndex == 6 ? AppColors.saturday : AppColors.text);
    Widget dot(Color c) => Container(
      width: 8,
      height: 8,
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    );
    final ordered = m?.ordered ?? const <HousingFamily?>[];
    final kinds = [
      for (final f in ordered)
        '${f == null ? '기타' : familyName[f]} ${m!.families[f]}',
    ].join(', ');
    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${date.month}월 ${date.day}일${has ? ', 공고 ${m.count}건($kinds)' : ', 공고 없음'}${isToday ? ', 오늘' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => onTap(date),
        child: Container(
          height: 62,
          margin: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.navySoft : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected
                  ? AppColors.navy
                  : (has ? AppColors.line : Colors.transparent),
              width: isSelected ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
          // 좁은 화면(휴대폰)에서도 칸을 넘치지 않도록 내용 전체를 칸 크기에 맞춰 줄인다
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: isToday
                      ? const BoxDecoration(
                          color: AppColors.navy,
                          shape: BoxShape.circle,
                        )
                      : null,
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isToday || isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: dayColor,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                if (has) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final f in ordered.take(3))
                        dot(f == null ? AppColors.muted : familyColor[f]!),
                      if (ordered.length > 3)
                        Text(
                          '+${ordered.length - 3}',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                            height: 1,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${m.count}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isPast ? const Color(0xFF4B5563) : AppColors.text,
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
