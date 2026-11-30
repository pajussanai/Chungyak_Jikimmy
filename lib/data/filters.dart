// 필터·분류 규칙(순수 Dart: 화면 코드 없이 실제 데이터로 검사할 수 있게 분리).
//
// - 주택 유형: 공개 데이터의 공급유형 코드(supplyType)를 임대/분양으로 묶는다. 새 유형을 만들지 않는다.
// - 일정 묶음: 달력 일정 종류 코드(A, S, R1 …)를 사용자 필터 단위로 묶는다.
// - 지역: 공개 데이터의 시·도 값 그대로. 전국·복수 지역·미확인은 지역을 골라도 제외하지 않는다.
// - 상태: 접수 단계(접수 예정·접수 중·접수 종료)와 모집 절차(진행 중·종료·일정 미정)를 섞지 않는다.
import 'dart:convert';

import 'models.dart';

/// 일정 묶음(필터·색 구분 단위)
enum EventGroup { apply, announce, docs, contract, notice, moveIn, other }

/// 일정 종류 코드 → 묶음. 서류제출 대상자 발표(DT)는 서류 절차로 묶는다(당첨자 발표와 구분).
EventGroup groupOf(String code) => switch (code) {
  'A' || 'S' || 'R1' || 'R2' || 'R3' || 'G' => EventGroup.apply,
  'W' => EventGroup.announce,
  'DT' || 'D' => EventGroup.docs,
  'C' || 'CS' => EventGroup.contract,
  'N' => EventGroup.notice,
  'MI' => EventGroup.moveIn,
  _ => EventGroup.other,
};

/// 주택 유형을 하나도 고르지 않은 상태(빈 집합은 '전체'라서 따로 표시). 어떤 공고와도 맞지 않는다.
const noneSelected = '__NONE__';

/// 기본 표시 묶음: 청약 접수·당첨자 발표·서류 제출(계약·모집공고·기타·입주 예정은 선택 표시)
const defaultGroups = {EventGroup.apply, EventGroup.announce, EventGroup.docs};

/// 주택 대분류
enum HousingCategory { rental, sale, other }

/// 임대주택(현재 데이터에 있는 공급유형 + 같은 성격의 기존 코드)
const rentalTypes = [
  'NATIONAL_RENT',
  'PURCHASE_RENT',
  'PERMANENT_RENT',
  'HAPPY',
  'PUBLIC_RENT',
  'LONG_JEONSE',
  'INTEGRATED_PUBLIC_RENT',
  'PRIVATE_RENT',
  'PUBLIC_SUPPORT_PRIVATE_RENT',
  'JEONSE_RENT',
];

/// 분양주택
const saleTypes = [
  'PRIVATE_SALE',
  'PUBLIC_SALE',
  'NEWLYWED_HOPE',
  'RANDOM',
  'ARBITRARY_SUPPLY',
  'RESUPPLY',
  'OFFICETEL',
  'URBAN_HOUSING',
  'PRE_SALE',
  'LODGING',
];

HousingCategory categoryOf(String? supplyType) {
  if (supplyType == null) return HousingCategory.other;
  if (rentalTypes.contains(supplyType)) return HousingCategory.rental;
  if (saleTypes.contains(supplyType)) return HousingCategory.sale;
  return HousingCategory.other;
}

/// 주택 계열(공급유형을 성격이 비슷한 것끼리 묶은 7개 계열). 색·필터·범례 단위.
enum HousingFamily {
  publicRent, // 영구·국민임대
  happy, // 행복주택
  purchaseJeonse, // 매입·전세
  conversionPrivate, // 분양전환·민간
  publicSale, // 공공분양
  privateSale, // 민영분양
  remainder, // 잔여세대(무순위·임의공급·재공급)
}

const familyTypes = {
  HousingFamily.publicRent: [
    'PERMANENT_RENT',
    'NATIONAL_RENT',
    'INTEGRATED_PUBLIC_RENT',
  ],
  HousingFamily.happy: ['HAPPY'],
  HousingFamily.purchaseJeonse: ['PURCHASE_RENT', 'LONG_JEONSE', 'JEONSE_RENT'],
  HousingFamily.conversionPrivate: [
    'PUBLIC_RENT',
    'PUBLIC_SUPPORT_PRIVATE_RENT',
    'PRIVATE_RENT',
  ],
  HousingFamily.publicSale: ['PUBLIC_SALE', 'NEWLYWED_HOPE', 'PRE_SALE'],
  HousingFamily.privateSale: [
    'PRIVATE_SALE',
    'OFFICETEL',
    'URBAN_HOUSING',
    'LODGING',
  ],
  HousingFamily.remainder: ['RANDOM', 'ARBITRARY_SUPPLY', 'RESUPPLY'],
};

/// 공급유형 → 계열(분류되지 않으면 null)
HousingFamily? familyOf(String? supplyType) {
  for (final e in familyTypes.entries) {
    if (e.value.contains(supplyType)) return e.key;
  }
  return null;
}

HousingCategory categoryOfFamily(HousingFamily f) => switch (f) {
  HousingFamily.publicRent ||
  HousingFamily.happy ||
  HousingFamily.purchaseJeonse ||
  HousingFamily.conversionPrivate => HousingCategory.rental,
  _ => HousingCategory.sale,
};

/// 통합 지역(공개 데이터에 같은 권역이 다른 표기로 들어 있는 경우): 고른 지역 → 함께 맞는 표기
const regionAliases = {
  '전남광주통합특별시': ['광주', '전남'],
};

/// 지역을 골라도 항상 보여 주는 값: 전국 공고, 'OO 외'(복수 지역), 지역 미확인
bool isWideRegion(String? r) =>
    r == null || r.isEmpty || r == '전국' || r.endsWith(' 외');

/// 시·도 선택 목록에 넣는 값(전국·복수 지역·통합 권역의 옛 표기는 제외)
bool isSelectableRegion(String r) =>
    !isWideRegion(r) && !regionAliases.values.any((a) => a.contains(r));

bool regionMatches(String? region, Set<String> selected) {
  if (selected.isEmpty || isWideRegion(region)) return true;
  if (selected.contains(region)) return true;
  for (final s in selected) {
    if (regionAliases[s]?.contains(region) ?? false) return true;
  }
  return false;
}

/// 상태 필터 값
const statusOptions = [
  'APPLY_UPCOMING', // 접수 예정: 접수 시작일이 오늘 이후
  'APPLYING', // 접수 중: 오늘이 접수 기간 안
  'APPLY_CLOSED', // 접수 종료: 접수 마감일이 오늘 이전(발표·계약은 남았을 수 있음)
  'IN_PROGRESS', // 모집 진행 중: 생명주기 예정·진행 중
  'FINISHED', // 모집 종료: 생명주기 종료(3개월 이내)·이력
  'UNSCHEDULED', // 일정 미정
  'CORRECTION', // 정정공고(출처 상태)
];

bool statusMatches(
  ListEntry? e,
  String? sourceStatus,
  String code,
  String today,
) {
  switch (code) {
    case 'CORRECTION':
      return (e?.status ?? sourceStatus) == 'CORRECTION';
    case 'APPLY_UPCOMING':
      return e?.applyStart != null && e!.applyStart!.compareTo(today) > 0;
    case 'APPLYING':
      return e?.applyStart != null &&
          e!.applyStart!.compareTo(today) <= 0 &&
          (e.applyEnd ?? e.applyStart)!.compareTo(today) >= 0;
    case 'APPLY_CLOSED':
      return e?.applyStart != null &&
          (e!.applyEnd ?? e.applyStart)!.compareTo(today) < 0;
    case 'IN_PROGRESS':
      return e != null && (e.state == 'OPEN' || e.state == 'UPCOMING');
    case 'FINISHED':
      return e != null && (e.state == 'CLOSED' || e.state == 'ARCHIVED');
    case 'UNSCHEDULED':
      return e != null && e.state == 'UNSCHEDULED';
  }
  return false;
}

/// 필터 조건. 빈 집합 = 전체(제한 없음). groups·showPast는 달력에만 쓴다.
class FilterSpec {
  final Set<String> regions, supplyTypes, sources, statuses;
  final Set<EventGroup> groups;
  final bool showPast;
  const FilterSpec({
    this.regions = const {},
    this.supplyTypes = const {},
    this.sources = const {},
    this.statuses = const {},
    this.groups = defaultGroups,
    this.showPast = true, // 지난 일정도 기본으로 보여 준다
  });

  static const all = FilterSpec();

  FilterSpec copyWith({
    Set<String>? regions,
    Set<String>? supplyTypes,
    Set<String>? sources,
    Set<String>? statuses,
    Set<EventGroup>? groups,
    bool? showPast,
  }) => FilterSpec(
    regions: regions ?? this.regions,
    supplyTypes: supplyTypes ?? this.supplyTypes,
    sources: sources ?? this.sources,
    statuses: statuses ?? this.statuses,
    groups: groups ?? this.groups,
    showPast: showPast ?? this.showPast,
  );

  /// 공고 단위 조건(지역·유형·출처·상태)
  bool matchesAnn({
    required String source,
    required String? region,
    required String? supplyType,
    required String? sourceStatus,
    required ListEntry? entry,
    required String today,
  }) {
    if (sources.isNotEmpty && !sources.contains(source)) return false;
    if (supplyTypes.isNotEmpty && !supplyTypes.contains(supplyType)) {
      return false;
    }
    if (!regionMatches(region, regions)) return false;
    if (statuses.isNotEmpty &&
        !statuses.any((s) => statusMatches(entry, sourceStatus, s, today))) {
      return false;
    }
    return true;
  }

  bool matchesEntry(ListEntry e, String today) => matchesAnn(
    source: e.source,
    region: e.region,
    supplyType: e.supplyType,
    sourceStatus: e.status,
    entry: e,
    today: today,
  );

  /// 달력 일정 조건: 공고 조건 + 일정 묶음 + (과거 숨김이면) 오늘 이전에 끝난 일정 제외
  bool matchesEvent(CalEvent ev, ListEntry? entry, String today) {
    if (!groups.contains(groupOf(ev.type))) return false;
    if (!showPast && !ev.isMonthPrecision) {
      if ((ev.end ?? ev.start).compareTo(today) < 0) return false;
    }
    if (!showPast && ev.isMonthPrecision) {
      if (ev.start.compareTo(today.substring(0, 7)) < 0) return false;
    }
    return matchesAnn(
      source: ev.ann.source,
      region: entry?.region ?? ev.ann.region,
      supplyType: ev.ann.supplyType,
      sourceStatus: ev.ann.status,
      entry: entry,
      today: today,
    );
  }

  Map<String, Object?> toJson() => {
    'regions': regions.toList()..sort(),
    'supplyTypes': supplyTypes.toList()..sort(),
    'sources': sources.toList()..sort(),
    'statuses': statuses.toList()..sort(),
    'groups': (groups.map((g) => g.name).toList()..sort()),
    'showPast': showPast,
  };

  factory FilterSpec.fromJson(Map<String, dynamic> j) {
    Set<String> s(String k) => {...(j[k] as List? ?? const []).cast<String>()};
    return FilterSpec(
      regions: s('regions'),
      supplyTypes: s('supplyTypes'),
      sources: s('sources'),
      statuses: s('statuses'),
      groups: j['groups'] == null
          ? defaultGroups
          : {
              for (final n in (j['groups'] as List).cast<String>())
                ...EventGroup.values.where((g) => g.name == n),
            },
      showPast: j['showPast'] != false,
    );
  }

  /// 같은 조건인지 비교(저장 중복 확인)
  String get signature => jsonEncode(toJson());
  @override
  bool operator ==(Object other) =>
      other is FilterSpec && other.signature == signature;
  @override
  int get hashCode => signature.hashCode;
}

/// 즐겨찾기 필터(브라우저 로컬 저장)
class SavedFilter {
  final String id, name;
  final FilterSpec spec;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
  const SavedFilter({
    required this.id,
    required this.name,
    required this.spec,
    required this.createdAt,
    this.lastUsedAt,
  });

  SavedFilter copyWith({String? name, DateTime? lastUsedAt}) => SavedFilter(
    id: id,
    name: name ?? this.name,
    spec: spec,
    createdAt: createdAt,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'spec': spec.toJson(),
    'createdAt': createdAt.toIso8601String(),
    if (lastUsedAt != null) 'lastUsedAt': lastUsedAt!.toIso8601String(),
  };

  factory SavedFilter.fromJson(Map<String, dynamic> j) => SavedFilter(
    id: j['id'] as String,
    name: j['name'] as String,
    spec: FilterSpec.fromJson((j['spec'] as Map).cast<String, dynamic>()),
    createdAt: DateTime.tryParse('${j['createdAt']}') ?? DateTime(2026),
    lastUsedAt: DateTime.tryParse('${j['lastUsedAt']}'),
  );
}

/// 관심 공고: 공고 키 + 저장 당시 요약(공고가 이력으로 옮겨지거나 목록에서 빠져도 사라지지 않게)
class Bookmark {
  final String key, title, source;
  final String? region, supplyType, detailUrl;
  final DateTime savedAt;
  const Bookmark({
    required this.key,
    required this.title,
    required this.source,
    this.region,
    this.supplyType,
    this.detailUrl,
    required this.savedAt,
  });

  Map<String, Object?> toJson() => {
    'key': key,
    'title': title,
    'source': source,
    if (region != null) 'region': region,
    if (supplyType != null) 'supplyType': supplyType,
    if (detailUrl != null) 'detailUrl': detailUrl,
    'savedAt': savedAt.toIso8601String(),
  };

  factory Bookmark.fromJson(Map<String, dynamic> j) => Bookmark(
    key: j['key'] as String,
    title: j['title'] as String,
    source: j['source'] as String,
    region: j['region'] as String?,
    supplyType: j['supplyType'] as String?,
    detailUrl: j['detailUrl'] as String?,
    savedAt: DateTime.tryParse('${j['savedAt']}') ?? DateTime(2026),
  );
}
