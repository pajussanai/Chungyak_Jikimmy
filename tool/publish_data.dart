// 공개 데이터 생성: 원본 달력 JSON v2 폴더 → 공개용 필드만 남긴 web/data/v1.
//
//   dart run tool/publish_data.dart --src <원본 data/v1 폴더> [--dry-run]
//
// - 원본 폴더는 읽기만 한다(경로는 실행 인자로만 받는다). 이 프로젝트의 web/data/v1만 바꾼다.
// - 공고 상세는 앱이 쓰는 필드만 남겨 다시 직렬화하고, SHA-256·파일명·월 파일의 상세 해시·index.json을 다시 만든다.
// - 공고 생명주기(src/lifecycle.dart): 상세 보관 공고는 상세 파일 + 공고 목록(list/active), 모집 종료 3개월이 지난
//   공고는 상세 파일을 정리하고 이력 목록(list/history)에 최소 정보만 남긴다. 달력은 같은 공고 데이터를 쓴다.
// - status.json은 공개용 형식(수집 결과·시각·건수)만 남긴다.
// - 같은 원본이면 같은 결과(재실행 시 변경 없음). 검사에 실패하면 대상 폴더를 바꾸지 않는다.
import 'dart:convert';
import 'dart:io';

import 'src/data_files.dart';
import 'src/lifecycle.dart';

Never fail(String msg) {
  stderr.writeln('중단: $msg');
  exit(1);
}

String? arg(List<String> args, String name) {
  final i = args.indexOf(name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}

/// 공고 상세 → 공개 필드(화면에서 쓰는 값만)
Map<String, Object?> publicDetail(Map<String, dynamic> j) {
  final region = (j['region'] as Map?)?.cast<String, dynamic>() ?? const {};
  // 과거 입주월: 연월·구분만(같은 값은 하나로)
  final mip = <String, Map<String, Object?>>{};
  for (final m in (j['moveInPast'] as List? ?? const []).cast<Map>()) {
    final v = {'yearMonth': m['yearMonth'], 'subType': m['subType'] ?? ''};
    mip['${v['yearMonth']}|${v['subType']}'] = v;
  }
  return {
    'key': j['key'],
    'title': j['title'],
    'source': j['source'],
    'organization': j['organization'],
    'supplyType': j['supplyType'],
    'status': j['status'],
    'noticeDate': j['noticeDate'],
    'closeDate': j['closeDate'],
    'detailUrl': j['detailUrl'], // 원문 공고 URL
    // 지역: 정규화 값 + 원문(정규화되지 않은 '전국'·'…외' 등을 보여 주기 위해 유지)
    'region': {'normalized': region['normalized'], 'raw': region['raw']},
    'events': [
      for (final e in (j['events'] as List).cast<Map>())
        {
          'type': e['type'],
          'subType': e['subType'] ?? '',
          'start': e['start'],
          'end': e['end'],
          'startTime': e['startTime'],
          'endTime': e['endTime'],
          'precision': e['precision'],
          'verification': e['verification'],
          if (e['displayLabel'] != null) 'displayLabel': e['displayLabel'],
          // 내부 규칙 코드 대신 '달력에 표시하지 않음'만 공개
          if (e['calendarHidden'] != null) 'hiddenInCalendar': true,
        },
    ],
    if (mip.isNotEmpty)
      'moveInPast': (mip.keys.toList()..sort()).map((k) => mip[k]).toList(),
  };
}

/// status.json → 공개 형식
Map<String, Object?> publicStatus(
  Map<String, dynamic> s,
  String dataVersion,
  DataCheck chk,
) {
  final c = (s['collection'] as Map?)?.cast<String, dynamic>() ?? const {};
  final cal = (s['calendar'] as Map?)?.cast<String, dynamic>() ?? const {};
  final src = (c['sources'] as Map?)?.cast<String, dynamic>() ?? const {};
  return {
    'schema': 1,
    'dataVersion': dataVersion,
    'generatedAt': s['generatedAt'],
    'collection': {
      'result': c['result'],
      'startedAt': c['startedAt'],
      'finishedAt': c['finishedAt'],
      'sources': {
        for (final MapEntry(:key, :value) in src.entries)
          key: {
            'result': (value as Map)['result'],
            'announcements': value['announcements'],
            'events': value['events'],
            if (value['skipReason'] != null) 'skipReason': value['skipReason'],
          },
      },
    },
    'calendar': {
      'generated': cal['generated'] == true,
      'generatedAt': cal['generatedAt'],
      'window': chk.index!['window'],
      'months': chk.months,
      'details': chk.details,
      // 달력(공개 데이터)에 실린 출처별 공고·일정 수(일정은 중복 없이). 수집 건수(collection.sources)와 다를 수 있음:
      // 표시 기간 밖 일정만 있는 공고, LH와 같은 공고로 확인된 마이홈 공고는 달력에 싣지 않는다
      'bySource': chk.bySource,
    },
  };
}

void main(List<String> args) {
  final srcArg = arg(args, '--src');
  if (srcArg == null) fail('원본 폴더를 --src <data/v1 폴더>로 지정하세요');
  final dryRun = args.contains('--dry-run');
  final projectDir = File.fromUri(Platform.script).parent.parent.absolute;
  final target = Directory('${projectDir.path}/web/data/v1');
  final srcDir = Directory(srcArg).absolute;
  String norm(String p) => p.replaceAll('\\', '/').toLowerCase();
  if (norm(srcDir.path).startsWith(norm(projectDir.path))) {
    fail('원본이 공개 폴더 안에 있음: ${srcDir.path}');
  }
  if (!File('${srcDir.path}/index.json').existsSync()) {
    fail('index.json 없음: ${srcDir.path}');
  }

  // 1) 원본 검사(읽기만): 경로·해시·상세 참조 일관성
  final src = readTree(srcDir);
  final chk = checkData(src);
  if (!chk.ok) fail('원본 데이터 검사 실패:\n  ${chk.errors.take(20).join('\n  ')}');
  final idx = chk.index!;

  // 생명주기 기준일: 달력 데이터 생성일(KST). 실행 시각을 쓰지 않으므로 같은 입력이면 같은 결과
  final srcStatus = src['status.json'] == null
      ? null
      : jsonDecode(utf8.decode(src['status.json']!)) as Map<String, dynamic>;
  final genAt = DateTime.tryParse(
    '${(srcStatus?['calendar'] as Map?)?['generatedAt']}',
  );
  if (genAt == null) fail('원본 status.json에 달력 생성 시각이 없어 생명주기 기준일을 정할 수 없음');
  final ref = ymd(genAt.toUtc().add(const Duration(hours: 9)));

  // 달력 월 파일에 실린 공고
  final onCalendar = <String>{};
  for (final v in (idx['months'] as Map).values) {
    final j = jsonDecode(utf8.decode(src[(v as Map)['file']]!)) as Map;
    for (final a in (j['a'] as List).cast<List>()) {
      onCalendar.add('${a[0]}');
    }
  }

  // 2) 상세 → 공개 필드 + 생명주기. 상세 보관 공고만 상세 파일(새 해시·파일명, 원본 파일명의 이름 부분 유지),
  //    이력 전환 공고는 history 목록의 최소 정보만 남긴다.
  final next = <String, List<int>>{};
  final newDetails = <String, String>{};
  final newShaOf = <String, String>{};
  final activeRows = <Map<String, Object?>>[];
  final historyRows = <Map<String, Object?>>[];
  final byState = <String, int>{};
  final details = (idx['details'] as Map).cast<String, String>();
  for (final MapEntry(key: k, value: path) in details.entries) {
    final raw = jsonDecode(utf8.decode(src[path]!)) as Map<String, dynamic>;
    final pub = publicDetail(raw);
    final lc = classify(
      pub,
      ref,
      firstSeenAt: raw['firstSeenAt'] as String?,
      lastSeenAt: raw['lastSeenAt'] as String?,
    );
    byState[lc.state] = (byState[lc.state] ?? 0) + 1;
    final region = pub['region'] as Map;
    final base = <String, Object?>{
      'key': k,
      'title': pub['title'],
      'source': pub['source'],
      'organization': pub['organization'],
      'region': region['normalized'] ?? region['raw'],
      'supplyType': pub['supplyType'],
      'status': pub['status'],
      'noticeDate': pub['noticeDate'],
      'applyStart': lc.applyStart,
      'applyEnd': lc.applyEnd,
      'lastDate': lc.lastDate,
      'detailUrl': pub['detailUrl'],
      'lastSeenAt': raw['lastSeenAt'], // 수집에서 마지막으로 확인된 시각(원본에 있을 때만)
    }..removeWhere((_, x) => x == null);
    if (!lc.keepsDetail) {
      historyRows.add({
        ...base,
        if (lc.winnerDate != null) 'winnerDate': lc.winnerDate,
      });
      continue;
    }
    activeRows.add({
      ...base,
      'state': lc.state,
      if (lc.reason != null) 'reason': lc.reason,
      'isNew': lc.isNew,
      'applying': lc.applying,
      if (lc.next != null) 'next': lc.next,
      if (pub['closeDate'] != null) 'closeDate': pub['closeDate'],
      'onCalendar': onCalendar.contains(k),
    });
    final body = canonicalJson(pub);
    final bytes = utf8.encode(body);
    final sha = sha256Hex(bytes);
    final stem = path.substring(
      0,
      path.length - '.${shaInName(path)}.json'.length,
    );
    final p = '$stem.$sha.json';
    next[p] = bytes;
    newDetails[k] = p;
    newShaOf[k] = sha;
  }

  // 3) 월 파일: 공고 요약의 상세 해시만 새 값으로, 나머지는 그대로 → 새 해시·파일명
  final months = <String, Object?>{};
  for (final MapEntry(key: ym, value: v)
      in (idx['months'] as Map).cast<String, dynamic>().entries) {
    final m = (v as Map).cast<String, dynamic>();
    final j = jsonDecode(utf8.decode(src[m['file']]!)) as Map<String, dynamic>;
    for (final a in (j['a'] as List).cast<List>()) {
      // 상세 보관 공고는 새 상세 해시, 이력 전환 공고는 상세 없음(null) → 앱은 이력 목록의 최소 정보를 보여 준다
      if (a.length > 6) a[6] = newShaOf['${a[0]}'];
    }
    final bytes = utf8.encode(canonicalJson(j));
    final sha = sha256Hex(bytes);
    final p = 'cal/$ym.$sha.json';
    next[p] = bytes;
    months[ym] = {...m, 'file': p, 'sha256': sha, 'bytes': bytes.length};
  }

  // 4) 공고 목록(상세 보관) · 이력 목록 → 해시 파일명
  Map<String, Object?> listFile(String name, List<Map<String, Object?>> rows) {
    rows.sort((a, b) => '${a['key']}'.compareTo('${b['key']}'));
    final bytes = utf8.encode(
      canonicalJson({'referenceDate': ref, 'rows': rows}),
    );
    final sha = sha256Hex(bytes);
    final p = 'list/$name.$sha.json';
    next[p] = bytes;
    return {'file': p, 'sha256': sha, 'count': rows.length};
  }

  final lists = {
    'active': listFile('active', activeRows),
    'history': listFile('history', historyRows),
  };

  // 5) index.json, status.json
  final idxBytes = utf8.encode(
    canonicalJson({
      ...idx,
      'months': months,
      'details': newDetails,
      'lists': lists,
      'lifecycle': {
        'referenceDate': ref,
        'closedRetentionMonths': closedRetentionMonths,
        'newDays': newDays,
      },
    }),
  );
  next['index.json'] = idxBytes;
  final stBytes = src['status.json'];
  if (stBytes != null) {
    final st = publicStatus(
      jsonDecode(utf8.decode(stBytes)) as Map<String, dynamic>,
      sha256Hex(idxBytes),
      chk,
    );
    // 공개 상세 파일 수(이력 전환 공고는 상세 없음)
    (st['calendar'] as Map)['details'] = newDetails.length;
    st['announcements'] = {
      'total': activeRows.length + historyRows.length,
      'active': activeRows.length,
      'history': historyRows.length,
      'byState': byState,
    };
    next['status.json'] = utf8.encode(
      const JsonEncoder.withIndent(' ').convert(st),
    );
  }

  // 5) 결과 검사(경로·해시·참조·이전 파일 없음·내부 필드 없음)
  final after = checkData(next, requireNoExtra: true, publicOnly: true);
  if (!after.ok) fail('공개 데이터 검사 실패:\n  ${after.errors.take(20).join('\n  ')}');

  // 6) 대상 폴더와 비교 후 반영: 내용 파일 → status.json → index.json → 이전 파일 삭제
  final before = readTree(target);
  String treeHash(Map<String, List<int>> t) => sha256Hex(
    utf8.encode(
      (t.keys.toList()..sort()).map((p) => '$p ${sha256Hex(t[p]!)}').join('\n'),
    ),
  );
  final added = next.keys.where((p) => !before.containsKey(p)).toList()..sort();
  final changed =
      next.keys
          .where(
            (p) =>
                before.containsKey(p) &&
                sha256Hex(before[p]!) != sha256Hex(next[p]!),
          )
          .toList()
        ..sort();
  final removed = before.keys.where((p) => !next.containsKey(p)).toList()
    ..sort();
  stdout.writeln(
    const JsonEncoder.withIndent(' ').convert({
      'source': srcDir.path,
      'target': target.path,
      'status.json': stBytes == null ? '원본에 없음(생성 안 함)' : '공개 형식으로 생성',
      'before': {'files': before.length, 'treeSha256': treeHash(before)},
      'after': {
        'files': next.length,
        'treeSha256': treeHash(next),
        'months': after.months,
        'details': after.details,
      },
      'added': added.length,
      'changed': changed,
      'removed': removed.length,
      'unchanged': next.length - added.length - changed.length,
      'dryRun': dryRun,
    }),
  );
  if (dryRun) return;
  if (added.isEmpty && changed.isEmpty && removed.isEmpty) {
    stdout.writeln('변경 없음');
    return;
  }
  void write(String p) {
    final f = File('${target.path}/$p');
    f.parent.createSync(recursive: true);
    final tmp = File('${f.path}.tmp')..writeAsBytesSync(next[p]!, flush: true);
    if (f.existsSync()) f.deleteSync();
    tmp.renameSync(f.path);
  }

  for (final p in [
    ...added,
    ...changed,
  ].where((p) => p != 'index.json' && p != 'status.json')) {
    write(p);
  }
  for (final p in ['status.json', 'index.json']) {
    if (added.contains(p) || changed.contains(p)) write(p);
  }
  for (final p in removed) {
    File('${target.path}/$p').deleteSync();
  }
  final disk = readTree(target);
  final fin = checkData(disk, requireNoExtra: true, publicOnly: true);
  if (!fin.ok || treeHash(disk) != treeHash(next)) {
    fail('반영 후 검사 실패:\n  ${fin.errors.take(20).join('\n  ')}');
  }
  stdout.writeln(
    '공개 데이터 갱신 완료: 추가 ${added.length}, 변경 ${changed.length}, 삭제 ${removed.length}',
  );
}
