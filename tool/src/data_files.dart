// 달력 JSON v2 데이터 폴더 검사(공개 데이터 생성 도구와 배포 검증이 함께 쓴다). dart:io 전용, 앱 번들에는 포함되지 않는다.
//
// 데이터 폴더 구조(data/v1):
//   index.json                    : {schema:2, window, legend, months{ym:{file,sha256,...}}, details{공고키: "ann/<이름>.<sha256>.json"}}
//   cal/YYYY-MM.<sha256>.json     : 월별 일정
//   ann/<이름>.<sha256>.json      : 공고 상세
//   status.json(선택)             : 수집·생성 상태(dataVersion = index.json의 SHA-256)
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;

String sha256Hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

/// 결정적 직렬화: 키 정렬, 공백 없음(같은 데이터 → 같은 바이트 → 같은 SHA-256)
String canonicalJson(Object? v) {
  Object? norm(Object? x) {
    if (x is Map) {
      final keys = x.keys.map((k) => '$k').toList()..sort();
      return {for (final k in keys) k: norm(x[k])};
    }
    if (x is List) return x.map(norm).toList();
    return x;
  }

  return jsonEncode(norm(v));
}

final _hashName = RegExp(r'\.([0-9a-f]{64})\.json$');

/// 파일 이름에 들어 있는 SHA-256(없으면 null)
String? shaInName(String path) => _hashName.firstMatch(path)?.group(1);

/// 폴더 안 모든 파일(상대 경로, '/' 구분) → 바이트
Map<String, List<int>> readTree(Directory dir) {
  final out = <String, List<int>>{};
  if (!dir.existsSync()) return out;
  final base = dir.absolute.uri;
  for (final f in dir.listSync(recursive: true).whereType<File>()) {
    final rel = Uri.decodeComponent(
      f.absolute.uri.path.substring(base.path.length),
    );
    out[rel] = f.readAsBytesSync();
  }
  return out;
}

/// 검사 결과
class DataCheck {
  final errors = <String>[];
  final notes = <String>[];

  /// 참조되는 파일(상대 경로) → 기대 SHA-256
  final referenced = <String, String>{};
  Map<String, dynamic>? index;
  int months = 0, events = 0, details = 0, listed = 0;

  /// 출처별 공개(달력) 데이터 건수: {출처: {announcements, events}}. 일정은 중복 없이 센 수
  final bySource = <String, Map<String, int>>{};

  /// 상세 경로가 index에 없어 상세 파일 내용으로 만든 경우 true(이전 형식 호환)
  bool detailsDerived = false;
  bool get ok => errors.isEmpty;
}

/// 데이터 폴더 파일들(files: 상대 경로 → 바이트)을 검사한다.
/// - index.json schema 2, 월 파일 존재·해시(index sha256 = 파일명 해시 = 내용 해시)
/// - 상세: index.details 경로 존재·해시, 월 파일 공고 요약의 상세 SHA-256·공고키와 일치
/// - [deriveDetails]가 true이고 index에 details가 없으면, 월 파일의 상세 SHA-256과 같은 해시의 상세 파일을 찾아
///   내용의 공고키·해시를 확인한 뒤 details를 만든다(파일명을 공고키로 조합하지 않음)
/// - [requireNoExtra]면 참조되지 않는 파일(오래된 파일)을 오류로 본다(status.json 제외)
/// - [publicOnly]면 모든 JSON에 내부 필드([internalKeys])가 없는지 확인한다(공개 배포 데이터)
DataCheck checkData(
  Map<String, List<int>> files, {
  bool deriveDetails = false,
  bool requireNoExtra = false,
  bool publicOnly = false,
}) {
  final r = DataCheck();
  final idxBytes = files['index.json'];
  if (idxBytes == null) {
    r.errors.add('index.json 없음');
    return r;
  }
  final Map<String, dynamic> idx;
  try {
    idx = jsonDecode(utf8.decode(idxBytes)) as Map<String, dynamic>;
  } catch (e) {
    r.errors.add('index.json 파싱 실패: $e');
    return r;
  }
  r.index = idx;
  if (idx['schema'] != 2) {
    r.errors.add('index.json schema ${idx['schema']} (2만 지원)');
  }

  // 월 파일
  final rowsByKey = <String, Set<String>>{}; // 공고키 → 월 파일에 적힌 상세 SHA-256
  final annBySource = <String, Set<String>>{};
  final evBySource = <String, Set<String>>{};
  final months = (idx['months'] as Map?)?.cast<String, dynamic>() ?? const {};
  for (final MapEntry(key: ym, value: v) in months.entries) {
    final m = (v as Map).cast<String, dynamic>();
    final path = '${m['file']}', sha = '${m['sha256']}';
    if (shaInName(path) != sha) {
      r.errors.add('월 $ym: 파일명 해시와 index sha256 불일치 ($path)');
    }
    final b = files[path];
    if (b == null) {
      r.errors.add('월 $ym: 파일 없음 ($path)');
      continue;
    }
    if (sha256Hex(b) != sha) {
      r.errors.add('월 $ym: 내용 해시 불일치 ($path)');
      continue;
    }
    r.referenced[path] = sha;
    final j = jsonDecode(utf8.decode(b)) as Map<String, dynamic>;
    if (j['m'] != ym) r.errors.add('월 $ym: 파일 안의 월 값 ${j['m']}');
    final ev = (j['e'] as List).length;
    if (m['events'] != ev) {
      r.errors.add('월 $ym: index events ${m['events']} ≠ 파일 $ev');
    }
    r.events += ev;
    final aRows = (j['a'] as List).cast<List>();
    for (final a in aRows) {
      if (a.length > 6 && a[6] != null) {
        rowsByKey.putIfAbsent('${a[0]}', () => {}).add('${a[6]}');
      }
      annBySource.putIfAbsent('${a[2]}', () => {}).add('${a[0]}');
    }
    // 여러 달에 걸친 일정은 달마다 들어 있으므로 (공고키+일정 값)으로 한 번만 센다
    for (final e in (j['e'] as List).cast<List>()) {
      final a = aRows[(e[0] as num).toInt()];
      evBySource
          .putIfAbsent('${a[2]}', () => {})
          .add(jsonEncode([a[0], ...e.sublist(1)]));
    }
  }
  r.months = months.length;
  for (final s in annBySource.keys) {
    r.bySource[s] = {
      'announcements': annBySource[s]!.length,
      'events': evBySource[s]?.length ?? 0,
    };
  }

  // 상세 파일
  var details = (idx['details'] as Map?)?.cast<String, dynamic>();
  if (details == null && deriveDetails) {
    // 이전 형식(index에 details 없음): 해시로 상세 파일을 찾는다
    final byHash = <String, String>{
      for (final p in files.keys)
        if (p.startsWith('ann/') && shaInName(p) != null) shaInName(p)!: p,
    };
    details = {};
    for (final MapEntry(key: k, value: shas) in rowsByKey.entries) {
      if (shas.length != 1) {
        r.errors.add('공고 $k: 월 파일마다 상세 SHA-256이 다름 $shas');
        continue;
      }
      final p = byHash[shas.first];
      if (p == null) {
        r.errors.add('공고 $k: 상세 SHA-256 ${shas.first}의 파일 없음');
        continue;
      }
      details[k] = p;
    }
    // 달력에 실리지 않은 공고의 상세 파일도 포함(파일 내용의 공고키로 등록, 해시는 아래에서 확인)
    for (final p in byHash.values) {
      if (details.containsValue(p)) continue;
      final k = (jsonDecode(utf8.decode(files[p]!)) as Map)['key'];
      if (k is! String) {
        r.errors.add('상세 파일에 공고키 없음: $p');
      } else if (details.containsKey(k)) {
        r.errors.add('공고 $k: 상세 파일이 둘 이상 ($p)');
      } else {
        details[k] = p;
      }
    }
    r.detailsDerived = true;
    r.notes.add('index.json에 details 없음 → 상세 파일 해시·내용으로 ${details.length}건 생성');
  }
  if (details == null) {
    if (rowsByKey.isNotEmpty) {
      r.errors.add('index.json에 details 없음(상세 ${rowsByKey.length}건 참조)');
    }
    details = {};
  }
  for (final MapEntry(key: k, value: v) in details.entries) {
    final path = '$v';
    final sha = shaInName(path);
    if (!path.startsWith('ann/') || sha == null) {
      r.errors.add('상세 $k: 경로 형식 오류 ($path)');
      continue;
    }
    final b = files[path];
    if (b == null) {
      r.errors.add('상세 $k: 파일 없음 ($path)');
      continue;
    }
    if (sha256Hex(b) != sha) {
      r.errors.add('상세 $k: 내용 해시 불일치 ($path)');
      continue;
    }
    final j = jsonDecode(utf8.decode(b)) as Map<String, dynamic>;
    if (j['key'] != k) r.errors.add('상세 $k: 파일 안의 공고키 ${j['key']}');
    final rows = rowsByKey[k];
    // 달력에 일정이 없는 공고(일정 미정·표시 기간 밖)도 공고 목록에 쓰이므로 월 파일 참조는 필수가 아니다
    if (rows != null && !(rows.length == 1 && rows.first == sha)) {
      r.errors.add('상세 $k: 월 파일 상세 SHA-256 $rows ≠ 경로 $sha');
    }
    r.referenced[path] = sha;
  }
  for (final k in rowsByKey.keys) {
    if (!details.containsKey(k)) {
      r.errors.add('공고 $k: 월 파일은 상세를 가리키지만 details에 없음');
    }
  }
  r.details = details.length;
  if (r.detailsDerived) {
    r.index = {...idx, 'details': details};
  }

  // 공고 목록(lists): 상세 보관 공고(active)·이력(history). 달력과 같은 공고 데이터인지 확인
  final lists = (idx['lists'] as Map?)?.cast<String, dynamic>();
  if (lists != null) {
    final keysOf = <String, Set<String>>{};
    for (final name in ['active', 'history']) {
      final ref = (lists[name] as Map?)?.cast<String, dynamic>();
      if (ref == null) {
        r.errors.add('lists.$name 없음');
        continue;
      }
      final path = '${ref['file']}', sha = '${ref['sha256']}';
      final b = files[path];
      if (shaInName(path) != sha || b == null || sha256Hex(b) != sha) {
        r.errors.add('목록 $name: 파일 없음 또는 해시 불일치 ($path)');
        continue;
      }
      r.referenced[path] = sha;
      final rows = ((jsonDecode(utf8.decode(b)) as Map)['rows'] as List)
          .cast<Map>();
      if (rows.length != ref['count']) {
        r.errors.add('목록 $name: count ${ref['count']} ≠ ${rows.length}');
      }
      keysOf[name] = {for (final x in rows) '${x['key']}'};
      if (keysOf[name]!.length != rows.length) {
        r.errors.add('목록 $name: 공고키 중복');
      }
    }
    final active = keysOf['active'] ?? const {};
    final history = keysOf['history'] ?? const {};
    if (active.intersection(history).isNotEmpty) {
      r.errors.add('공고가 목록과 이력에 동시에 있음');
    }
    // 상세 파일 = 상세 보관 공고 전부(이력 전환 공고는 상세 없음)
    if (!(details.keys.toSet().containsAll(active) &&
        active.containsAll(details.keys))) {
      r.errors.add('details와 상세 보관 목록(active)의 공고가 다름');
    }
    // 달력의 모든 공고는 목록 또는 이력에 있다(달력과 목록은 같은 공고 데이터)
    final onCal = annBySource.values.expand((x) => x).toSet();
    final missing = onCal.difference(active.union(history));
    if (missing.isNotEmpty) {
      r.errors.add('달력 공고 ${missing.length}건이 목록·이력에 없음');
    }
    r.listed = active.length + history.length;
  }

  // status.json(선택): 있으면 형식과 dataVersion 확인
  final st = files['status.json'];
  if (st != null) {
    try {
      final s = jsonDecode(utf8.decode(st)) as Map<String, dynamic>;
      if (s['schema'] != 1) r.errors.add('status.json schema ${s['schema']}');
      if (s['dataVersion'] != sha256Hex(idxBytes)) {
        r.errors.add('status.json dataVersion이 index.json SHA-256과 다름');
      }
      // 출처별 공개 건수가 있으면 실제 데이터에서 센 값과 같아야 한다
      final pub = ((s['calendar'] as Map?)?['bySource'] as Map?)
          ?.cast<String, dynamic>();
      if (pub != null && canonicalJson(pub) != canonicalJson(r.bySource)) {
        r.errors.add(
          'status.json 출처별 공개 건수 ${canonicalJson(pub)} ≠ 실제 ${canonicalJson(r.bySource)}',
        );
      }
    } catch (e) {
      r.errors.add('status.json 파싱 실패: $e');
    }
  }

  if (requireNoExtra) {
    final extra =
        files.keys
            .where(
              (p) =>
                  p != 'index.json' &&
                  p != 'status.json' &&
                  !r.referenced.containsKey(p),
            )
            .toList()
          ..sort();
    if (extra.isNotEmpty) {
      r.errors.add(
        '참조되지 않는 파일 ${extra.length}개(예: ${extra.take(3).join(', ')})',
      );
    }
  }
  if (publicOnly) {
    final found = <String, int>{};
    for (final MapEntry(key: p, value: b) in files.entries) {
      if (!p.endsWith('.json')) continue;
      for (final k in internalKeysIn(jsonDecode(utf8.decode(b)))) {
        found[k] = (found[k] ?? 0) + 1;
      }
    }
    if (found.isNotEmpty) r.errors.add('공개 데이터에 내부 필드 있음: $found');
  }
  return r;
}

/// 공개 데이터에 있으면 안 되는 내부 필드(DB 행 번호, 원본 필드명, 내부 규칙 코드, 내부 실행 정보 등)
const internalKeys = {
  'eventId',
  'sourceField',
  'calendarHidden',
  'basis',
  'statusRaw',
  'supplyTypeRaw',
  'links',
  'externalId',
  'runId',
  'finishedAtBasis',
  'generatedBy',
  'syncLog',
  'reportErrors',
};

/// JSON 값 안(중첩 포함)에서 발견한 내부 필드 이름
Iterable<String> internalKeysIn(Object? v) sync* {
  if (v is Map) {
    for (final MapEntry(:key, :value) in v.entries) {
      if (internalKeys.contains(key)) yield '$key';
      yield* internalKeysIn(value);
    }
  } else if (v is List) {
    for (final x in v) {
      yield* internalKeysIn(x);
    }
  }
}
