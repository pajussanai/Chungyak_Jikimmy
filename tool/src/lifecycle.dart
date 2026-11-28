// 공고 생명주기(공개 데이터 보존 정책). 기준일은 달력 데이터 생성일(KST)로, 실행 시각과 무관하게 같은 입력이면 같은 결과.
//
// 상세 보관(상세 파일 + 전체 일정 유지)
//   - UNSCHEDULED 일정 미정: 접수·발표·서류·계약 등 모집 절차 일정이 없음(종료일 불명 → 이력 전환하지 않음)
//   - UPCOMING   예정: 첫 일정이 기준일 이후
//   - OPEN       진행 중: 마지막 일정이 기준일 이후(같은 날 포함)
//   - CLOSED     종료 3개월 이내: 마지막 일정이 기준일 전이고, 기준일 3개월 전 이후
//                예외(reason=SOURCE_ACTIVE): 출처가 직접 준 상태(LH·SH)가 '진행'이고 최근 14일 안에 다시 확인된 공고는
//                경과 기간과 관계없이 CLOSED로 남긴다(진행 중인 공고를 기간 경과만으로 이력 전환하지 않음).
//                14일 넘게 재확인되지 않은 상태값은 인정하지 않으므로 오래된 상태값·수집 중단으로 영구 보관되지 않는다.
//                신규 발견 여부(isNew)는 '신규' 표시에만 쓰고 보관·이력 판단에는 쓰지 않는다.
// 이력 전환(상세 파일 정리, 목록용 최소 정보만 history에 유지)
//   - ARCHIVED   마지막 일정 + 3개월 < 기준일
//
// '일정'은 모집 절차 일정만 본다: 공고일(NOTICE)과 입주 예정(MOVE_IN, 단지 일정)은 생명주기 계산에서 제외.
// 3개월은 수집일이 아니라 공고의 마지막 모집 절차 일정(없으면 공고 마감일) 기준.

const closedRetentionMonths = 3;
const newDays = 7;

/// 출처가 상태를 직접 주는 곳(청약홈·마이홈 상태는 수집기가 일정으로 계산한 값이라 제외)
const sourceStatusDirect = {'LH', 'SH_PORTAL'};
const sourceFreshDays = 14;
const applyTypes = {'APPLY', 'SPECIAL', 'RANK1', 'RANK2', 'RANK3', 'GENERAL'};
const _excluded = {'NOTICE', 'MOVE_IN'};

String _two(int n) => n.toString().padLeft(2, '0');
String ymd(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// 기준일에서 n개월 전(같은 날짜가 없으면 그 달 말일)
String monthsBefore(String ref, int n) {
  final d = DateTime.parse(ref);
  final first = DateTime(d.year, d.month - n, 1);
  final last = DateTime(first.year, first.month + 1, 0).day;
  return ymd(DateTime(first.year, first.month, d.day > last ? last : d.day));
}

String daysBefore(String ref, int n) =>
    ymd(DateTime.parse(ref).subtract(Duration(days: n)));

/// 일정의 시작·끝(YYYY-MM-DD). 월 단위는 그 달 1일~말일
(String, String) span(Map e) {
  final s = '${e['start']}';
  final en = e['end'] == null ? null : '${e['end']}';
  if (e['precision'] == 'MONTH' || s.length == 7) {
    final d = DateTime.parse('$s-01');
    return ('$s-01', ymd(DateTime(d.year, d.month + 1, 0)));
  }
  return (s, en ?? s);
}

class Lifecycle {
  final String state; // UNSCHEDULED | UPCOMING | OPEN | CLOSED | ARCHIVED
  final String? reason; // CLOSED 유지 사유: SOURCE_ACTIVE
  final String? firstDate, lastDate, applyStart, applyEnd, winnerDate;
  final bool isNew, applying;
  final Map<String, Object?>? next; // 기준일 이후(또는 진행 중) 첫 일정
  const Lifecycle({
    required this.state,
    this.reason,
    this.firstDate,
    this.lastDate,
    this.applyStart,
    this.applyEnd,
    this.winnerDate,
    required this.isNew,
    required this.applying,
    this.next,
  });
  bool get keepsDetail => state != 'ARCHIVED';
}

/// [d]: 공개 상세(publicDetail 결과), [ref]: 기준일 YYYY-MM-DD, [firstSeenAt]: 처음 발견 시각(없으면 공고일로 신규 판단)
Lifecycle classify(
  Map<String, Object?> d,
  String ref, {
  String? firstSeenAt,
  String? lastSeenAt,
}) {
  final events = (d['events'] as List).cast<Map>();
  final rel = events.where((e) => !_excluded.contains(e['type'])).toList();
  final dates = <String>[];
  String? aStart, aEnd, winner;
  for (final e in rel) {
    final (s, en) = span(e);
    dates
      ..add(s)
      ..add(en);
    if (applyTypes.contains(e['type'])) {
      if (aStart == null || s.compareTo(aStart) < 0) aStart = s;
      if (aEnd == null || en.compareTo(aEnd) > 0) aEnd = en;
    }
    if (e['type'] == 'WINNER' && (winner == null || s.compareTo(winner) > 0)) {
      winner = s;
    }
  }
  // 공고 마감일은 모집 절차 일정이 있을 때만 종료일 판단에 더한다(일정이 없으면 일정 미정으로 상세 보관)
  final close = d['closeDate'] as String?;
  if (close != null && rel.isNotEmpty) dates.add(close);
  dates.sort();

  final seen = (firstSeenAt ?? d['noticeDate'] as String?);
  final seenDay = seen == null || seen.length < 10
      ? null
      : seen.substring(0, 10);
  final isNew =
      seenDay != null &&
      seenDay.compareTo(daysBefore(ref, newDays)) >= 0 &&
      seenDay.compareTo(ref) <= 0;
  final applying =
      aStart != null &&
      rel.any((e) {
        if (!applyTypes.contains(e['type'])) return false;
        final (s, en) = span(e);
        return s.compareTo(ref) <= 0 && en.compareTo(ref) >= 0;
      });

  // 다음 일정: 공고일 제외, 끝나지 않은 일정 중 시작이 가장 이른 것(입주 예정 포함)
  Map<String, Object?>? next;
  for (final e
      in events.where((e) => e['type'] != 'NOTICE').toList()
        ..sort((a, b) => span(a).$1.compareTo(span(b).$1))) {
    final (s, en) = span(e);
    if (en.compareTo(ref) >= 0) {
      next = {
        'type': e['type'],
        if ('${e['subType'] ?? ''}'.isNotEmpty) 'subType': e['subType'],
        if (e['displayLabel'] != null) 'label': e['displayLabel'],
        'start': e['start'],
        if (e['end'] != null) 'end': e['end'],
      };
      break;
    }
  }

  Lifecycle make(String state, {String? reason}) => Lifecycle(
    state: state,
    reason: reason,
    firstDate: dates.isEmpty ? null : dates.first,
    lastDate: dates.isEmpty ? null : dates.last,
    applyStart: aStart,
    applyEnd: aEnd,
    winnerDate: winner,
    isNew: isNew,
    applying: applying,
    next: next,
  );

  if (dates.isEmpty) return make('UNSCHEDULED');
  if (dates.first.compareTo(ref) > 0) return make('UPCOMING');
  if (dates.last.compareTo(ref) >= 0) return make('OPEN');
  if (dates.last.compareTo(monthsBefore(ref, closedRetentionMonths)) >= 0) {
    return make('CLOSED');
  }
  final seenRecently =
      lastSeenAt != null &&
      lastSeenAt.length >= 10 &&
      lastSeenAt.substring(0, 10).compareTo(daysBefore(ref, sourceFreshDays)) >= 0;
  if (d['status'] == 'ACTIVE' &&
      sourceStatusDirect.contains(d['source']) &&
      seenRecently) {
    return make('CLOSED', reason: 'SOURCE_ACTIVE');
  }
  return make('ARCHIVED');
}
