// 달력 JSON v2(schema 2) 공개 데이터 모델. 데이터는 tool/publish_data.dart가 공개 필드만 남겨 만든다.
//
// index.json : {schema, window{from,to}, legend, months{ "YYYY-MM": {file, sha256, events, announcements, bytes} },
//               details{ 공고키: "ann/<이름>.<sha256>.json" }}
// cal/YYYY-MM.<sha256>.json : {m, a:[[공고키, 제목, 출처, 정규화지역|null, 공급유형, 상태, 상세SHA|null]], e:[[공고번호, 종류코드, 세부, 시작, 끝|null, 시작시각|null, 끝시각|null, 플래그3]]}
// 상세 파일 경로는 index.json details에 적힌 값만 쓴다(앱이 파일명을 만들지 않음).
// status.json(선택) : 수집·생성 상태. 없거나 읽지 못해도 달력·상세는 동작한다.

enum DayRole { single, start, end, ongoing }

class MonthRef {
  final String month; // YYYY-MM
  final String file;
  final String sha256;
  final int events;
  const MonthRef(this.month, this.file, this.sha256, this.events);
}

class CalendarIndex {
  final int schema;
  final String windowFrom, windowTo;
  final Map<String, MonthRef> months;

  /// 공고키 → 상세 파일 경로(이전 형식 index에는 없을 수 있음 → 상세 없음으로 처리)
  final Map<String, String> details;

  /// 공고 목록 파일: active(상세 보관), history(이력). 이전 형식 index에는 없음
  final Map<String, MonthRef> lists;
  const CalendarIndex(
    this.schema,
    this.windowFrom,
    this.windowTo,
    this.months,
    this.details, [
    this.lists = const {},
  ]);

  factory CalendarIndex.fromJson(Map<String, dynamic> j) {
    final months = <String, MonthRef>{};
    (j['months'] as Map<String, dynamic>).forEach((k, v) {
      final m = v as Map<String, dynamic>;
      months[k] = MonthRef(
        k,
        m['file'] as String,
        m['sha256'] as String,
        (m['events'] as num).toInt(),
      );
    });
    final w = j['window'] as Map<String, dynamic>;
    return CalendarIndex(
      (j['schema'] as num).toInt(),
      w['from'] as String,
      w['to'] as String,
      months,
      (j['details'] as Map<String, dynamic>? ?? const {})
          .cast<String, String>(),
      {
        for (final MapEntry(:key, :value)
            in (j['lists'] as Map<String, dynamic>? ?? const {}).entries)
          key: MonthRef(
            key,
            (value as Map)['file'] as String,
            value['sha256'] as String,
            (value['count'] as num).toInt(),
          ),
      },
    );
  }
}

/// status.json(schema 1). 값은 수집 보고서에 기록된 것만 들어 있다.
class SourceStatus {
  final String source, result; // result: SUCCESS | FAILED | SKIPPED | MISSING
  final int? fetchedRows, announcements, events;
  final String? skipReason; // SKIPPED 사유(OPERATION_NOT_APPROVED, DAILY_BUDGET 등)
  const SourceStatus(
    this.source,
    this.result,
    this.fetchedRows,
    this.announcements,
    this.events, [
    this.skipReason,
  ]);
}

class DataStatus {
  final String? collectionResult; // SUCCESS | PARTIAL | FAILED
  final DateTime? collectionFinishedAt, calendarGeneratedAt;
  final bool calendarGenerated;
  final List<SourceStatus> sources;

  /// 달력(공개 데이터)에 실린 출처별 (공고 수, 일정 수)
  final Map<String, (int, int)> published;
  const DataStatus({
    this.published = const {},
    this.collectionResult,
    this.collectionFinishedAt,
    this.calendarGeneratedAt,
    required this.calendarGenerated,
    required this.sources,
  });

  /// 'YYYY-MM-DDTHH:MM:SS+09:00' → 한국 시각(KST)의 날짜·시각 값
  static DateTime? _kst(Object? s) {
    final t = s is String ? DateTime.tryParse(s) : null;
    return t?.toUtc().add(const Duration(hours: 9));
  }

  factory DataStatus.fromJson(Map<String, dynamic> j) {
    if (j['schema'] != 1) {
      throw FormatException('status.json schema ${j['schema']}');
    }
    final c = (j['collection'] as Map?)?.cast<String, dynamic>() ?? const {};
    final cal = (j['calendar'] as Map?)?.cast<String, dynamic>() ?? const {};
    final src = (c['sources'] as Map?)?.cast<String, dynamic>() ?? const {};
    int? n(Object? v) => v is num ? v.toInt() : null;
    return DataStatus(
      collectionResult: c['result'] as String?,
      collectionFinishedAt: _kst(c['finishedAt']),
      calendarGeneratedAt: _kst(cal['generatedAt']),
      calendarGenerated: cal['generated'] == true,
      published: {
        for (final MapEntry(:key, :value)
            in ((cal['bySource'] as Map?)?.cast<String, dynamic>() ?? const {})
                .entries)
          key: (
            n((value as Map)['announcements']) ?? 0,
            n(value['events']) ?? 0,
          ),
      },
      sources: [
        for (final MapEntry(:key, :value) in src.entries)
          () {
            final m = (value as Map).cast<String, dynamic>();
            return SourceStatus(
              key,
              '${m['result']}',
              n(m['fetchedRows']),
              n(m['announcements']),
              n(m['events']),
              m['skipReason'] as String?,
            );
          }(),
      ],
    );
  }
}

class AnnSummary {
  final String key; // 출처:외부ID
  final String title;
  final String source; // APPLYHOME | LH | MYHOME | SH_PORTAL
  final String? region; // 정규화 지역(복수지역·미분류는 null)
  final String? supplyType;
  final String? status;
  final String? detailSha;
  const AnnSummary(
    this.key,
    this.title,
    this.source,
    this.region,
    this.supplyType,
    this.status,
    this.detailSha,
  );
}

class CalEvent {
  final AnnSummary ann;
  final String type; // 종류 코드: A, S, R1, R2, R3, G, DT, D, W, C, CS, MI, N, O
  final String subType;
  final String start; // DAY: YYYY-MM-DD, MONTH: YYYY-MM
  final String? end;
  final String? startTime, endTime;
  final String flags; // 정밀도(D/M)·출처(A/T/M)·검증(S/U/V)
  const CalEvent(
    this.ann,
    this.type,
    this.subType,
    this.start,
    this.end,
    this.startTime,
    this.endTime,
    this.flags,
  );

  bool get isMonthPrecision => flags.isNotEmpty && flags[0] == 'M';
  String get origin =>
      flags.length > 1 ? flags[1] : '?'; // A=API, T=본문 추출, M=수동
  String get verification =>
      flags.length > 2 ? flags[2] : '?'; // S=구조화, U=원문 미확인, V=원문 확인
  bool get unverified => verification == 'U';

  /// 일 단위 일정이 그 날짜에 걸치는지(월 단위 일정은 특정 날짜에 표시하지 않는다)
  bool coversDay(String ymd) {
    if (isMonthPrecision) return false;
    final last = end ?? start;
    return start.compareTo(ymd) <= 0 && ymd.compareTo(last) <= 0;
  }

  /// 그 날짜에서의 역할: single(하루 일정), start(기간 시작일), end(기간 마지막 날), ongoing(기간 중간), null(해당 없음)
  DayRole? roleOn(String ymd) {
    if (!coversDay(ymd)) return null;
    if (end == null || end == start) return DayRole.single;
    if (ymd == start) return DayRole.start;
    if (ymd == end) return DayRole.end;
    return DayRole.ongoing;
  }
}

class MonthData {
  final String month;
  final List<AnnSummary> announcements;
  final List<CalEvent> events;
  const MonthData(this.month, this.announcements, this.events);

  factory MonthData.fromJson(Map<String, dynamic> j) {
    final anns = [
      for (final a in (j['a'] as List).cast<List>())
        AnnSummary(
          a[0] as String,
          a[1] as String,
          a[2] as String,
          a[3] as String?,
          a[4] as String?,
          a[5] as String?,
          a[6] as String?,
        ),
    ];
    final evs = [
      for (final e in (j['e'] as List).cast<List>())
        CalEvent(
          anns[(e[0] as num).toInt()],
          e[1] as String,
          (e[2] ?? '') as String,
          e[3] as String,
          e[4] as String?,
          e[5] as String?,
          e[6] as String?,
          e[7] as String,
        ),
    ];
    return MonthData(j['m'] as String, anns, evs);
  }

  List<CalEvent> eventsOn(String ymd) =>
      events.where((e) => e.coversDay(ymd)).toList();

  /// 그 날 시작·마감·하루 일정(달력 표시 대상)
  List<CalEvent> keyEventsOn(String ymd) => events.where((e) {
    final r = e.roleOn(ymd);
    return r != null && r != DayRole.ongoing;
  }).toList();

  /// 그 날 기간 중인 일정(시작·마감일이 아닌 날)
  List<CalEvent> ongoingOn(String ymd) =>
      events.where((e) => e.roleOn(ymd) == DayRole.ongoing).toList();
  List<CalEvent> get monthPrecisionEvents =>
      events.where((e) => e.isMonthPrecision).toList();
}

/// 공개 상세 파일의 일정(내부 행 번호·원본 필드명·규칙 코드 없음)
class DetailEvent {
  final String type, subType, start;
  final String? end, startTime, endTime, precision, verification, displayLabel;

  /// 달력에는 표시하지 않는 일정(예: 순위별 접수가 있을 때의 전체 접수기간)
  final bool hiddenInCalendar;
  const DetailEvent(
    this.type,
    this.subType,
    this.start,
    this.end,
    this.startTime,
    this.endTime,
    this.precision,
    this.verification,
    this.displayLabel,
    this.hiddenInCalendar,
  );
}

/// 공개 상세 파일(ann/…): 화면에 쓰는 필드만 들어 있다.
class AnnDetail {
  final String key, title, source;
  final String? organization,
      supplyType,
      detailUrl,
      status,
      noticeDate,
      closeDate;
  final String? regionRaw, regionNormalized;
  final List<DetailEvent> events;
  final List<Map<String, dynamic>> moveInPast; // 공고 속성(달력 일정 아님)
  const AnnDetail({
    required this.key,
    required this.title,
    required this.source,
    this.organization,
    this.supplyType,
    this.detailUrl,
    this.status,
    this.noticeDate,
    this.closeDate,
    this.regionRaw,
    this.regionNormalized,
    required this.events,
    required this.moveInPast,
  });

  factory AnnDetail.fromJson(Map<String, dynamic> j) {
    final r = (j['region'] as Map?)?.cast<String, dynamic>() ?? const {};
    return AnnDetail(
      key: j['key'] as String,
      title: j['title'] as String,
      source: j['source'] as String,
      organization: j['organization'] as String?,
      supplyType: j['supplyType'] as String?,
      detailUrl: j['detailUrl'] as String?,
      status: j['status'] as String?,
      noticeDate: j['noticeDate'] as String?,
      closeDate: j['closeDate'] as String?,
      regionRaw: r['raw'] as String?,
      regionNormalized: r['normalized'] as String?,
      events: [
        for (final e
            in (j['events'] as List? ?? const []).cast<Map<String, dynamic>>())
          DetailEvent(
            e['type'] as String,
            (e['subType'] ?? '') as String,
            e['start'] as String,
            e['end'] as String?,
            e['startTime'] as String?,
            e['endTime'] as String?,
            e['precision'] as String?,
            e['verification'] as String?,
            e['displayLabel'] as String?,
            e['hiddenInCalendar'] == true,
          ),
      ],
      moveInPast: (j['moveInPast'] as List? ?? const [])
          .cast<Map<String, dynamic>>(),
    );
  }
}

/// 공고 목록 한 줄(list/active·list/history). 달력과 같은 공고 데이터에서 만든다.
class ListEntry {
  final String key, title, source;
  final String? organization, region, supplyType, status, detailUrl;

  /// 생명주기: UNSCHEDULED 일정 미정 | UPCOMING 예정 | OPEN 진행 중 | CLOSED 종료 3개월 이내 | ARCHIVED 이력
  final String state;
  final bool isNew, applying, onCalendar;
  final String? noticeDate, applyStart, applyEnd, lastDate, winnerDate;
  final String? lastSeenAt;
  final Map<String, dynamic>?
  next; // 다음(또는 진행 중) 일정 {type, subType?, label?, start, end?}
  const ListEntry({
    required this.key,
    required this.title,
    required this.source,
    this.organization,
    this.region,
    this.supplyType,
    this.status,
    this.detailUrl,
    required this.state,
    this.isNew = false,
    this.applying = false,
    this.onCalendar = false,
    this.noticeDate,
    this.applyStart,
    this.applyEnd,
    this.lastDate,
    this.winnerDate,
    this.lastSeenAt,
    this.next,
  });

  factory ListEntry.fromJson(Map<String, dynamic> j, {bool history = false}) =>
      ListEntry(
        key: j['key'] as String,
        title: j['title'] as String,
        source: j['source'] as String,
        organization: j['organization'] as String?,
        region: j['region'] as String?,
        supplyType: j['supplyType'] as String?,
        status: j['status'] as String?,
        detailUrl: j['detailUrl'] as String?,
        state: history ? 'ARCHIVED' : (j['state'] as String? ?? 'UNSCHEDULED'),
        isNew: j['isNew'] == true,
        applying: j['applying'] == true,
        onCalendar: j['onCalendar'] == true,
        noticeDate: j['noticeDate'] as String?,
        applyStart: j['applyStart'] as String?,
        applyEnd: j['applyEnd'] as String?,
        lastDate: j['lastDate'] as String?,
        winnerDate: j['winnerDate'] as String?,
        lastSeenAt: j['lastSeenAt'] as String?,
        next: (j['next'] as Map?)?.cast<String, dynamic>(),
      );
}
