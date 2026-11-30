// 공고 키 변경(SH 식별자) 대응 시험: 책갈피 변환 규칙, 한 번만 적용, 실제 공개 데이터와의 연결.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:chungyak_jikimmy/data/app_state.dart';
import 'package:chungyak_jikimmy/data/filters.dart';
import 'package:chungyak_jikimmy/data/key_aliases.dart';
import 'package:chungyak_jikimmy/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Bookmark bm(String key, String saved, {String title = '옛 제목'}) => Bookmark(
  key: key,
  title: title,
  source: key.split(':').first,
  detailUrl: 'https://old/$key',
  savedAt: DateTime.parse(saved),
);

/// 로컬 공개 데이터(web/data/v1)를 읽는 저장소
CalendarRepository localRepo() => CalendarRepository(
  (path) async =>
      Uint8List.fromList(File('web/data/v1/$path').readAsBytesSync()),
);

void main() {
  test('대응표: 4건, 이전·새 키 중복 없음, 연쇄 없음', () {
    final olds = keyAliases.map((a) => a.oldKey).toSet();
    final news = keyAliases.map((a) => a.newKey).toSet();
    expect(keyAliases.length, 4);
    expect(olds, {
      'SH_PORTAL:16',
      'SH_PORTAL:21',
      'SH_PORTAL:48',
      'SH_PORTAL:49',
    });
    expect(news.length, 4);
    expect(olds.intersection(news), isEmpty);
    for (final a in keyAliases) {
      expect(a.newKey, startsWith('SH_PORTAL:ish-'));
      expect(
        a.detailUrl,
        endsWith('seq=${a.newKey.substring('SH_PORTAL:ish-'.length)}'),
      );
    }
  });

  test('변환: 순서 유지, 제목·링크 갱신, 같은 공고 합침, 다른 책갈피 그대로', () {
    final input = [
      bm('SH_PORTAL:16', '2026-11-29T10:00:00'),
      bm('LH:123', '2026-11-29T11:00:00', title: 'LH 공고'),
      bm('SH_PORTAL:ish-303557', '2026-12-02T09:00:00', title: '새 키'),
      bm('SH_PORTAL:48', '2026-11-30T09:00:00'),
      bm('SH_PORTAL:49', '2026-11-30T12:00:00'),
    ];
    final r = migrateBookmarkKeys(input, appliedVersion: 0);
    expect(r.skipped, isFalse);
    expect(r.bookmarks.map((b) => b.key), [
      'SH_PORTAL:ish-309467',
      'LH:123',
      'SH_PORTAL:ish-303557',
      'SH_PORTAL:ish-303480',
    ]);
    expect(r.converted, 2);
    expect(r.merged, 1);
    expect(r.bookmarks[0].title, keyAliases[0].title);
    expect(r.bookmarks[0].detailUrl, keyAliases[0].detailUrl);
    expect(r.bookmarks[0].savedAt, DateTime.parse('2026-11-29T10:00:00'));
    expect(identical(r.bookmarks[1], input[1]), isTrue);
    expect(r.bookmarks[2].savedAt, DateTime.parse('2026-11-30T09:00:00'));
  });

  test('한 번만: 적용 버전 이상이면 건너뜀, 다시 돌려도 변화 없음', () {
    final first = migrateBookmarkKeys([
      bm('SH_PORTAL:21', '2026-11-29T10:00:00'),
    ], appliedVersion: 0);
    final skipped = migrateBookmarkKeys(
      first.bookmarks,
      appliedVersion: keyAliasVersion,
    );
    expect(skipped.skipped, isTrue);
    expect(identical(skipped.bookmarks, first.bookmarks), isTrue);
    final rerun = migrateBookmarkKeys(first.bookmarks, appliedVersion: 0);
    expect(rerun.converted + rerun.merged, 0);
    expect(rerun.bookmarks.map((b) => b.key), ['SH_PORTAL:ish-308944']);
  });

  test('공개 데이터: 새 키 4개는 공고 목록에 있고 이전 키는 없음', () async {
    final repo = localRepo();
    final keys = {
      for (final n in ['active', 'history'])
        for (final e in await repo.list(n)) e.key,
    };
    for (final a in keyAliases) {
      expect(keys, contains(a.newKey), reason: a.newKey);
      expect(keys, isNot(contains(a.oldKey)), reason: a.oldKey);
    }
    expect(
      keys.where(
        (k) => k.startsWith('SH_PORTAL:') && !k.startsWith('SH_PORTAL:ish-'),
      ),
      isEmpty,
    );
  });

  test('앱 시작: 저장된 이전 키 책갈피 4개가 새 공고와 연결되고, 두 번째 시작에서는 다시 바꾸지 않음', () async {
    final saved = [
      for (final a in keyAliases) bm(a.oldKey, '2026-11-29T10:00:00').toJson(),
    ];
    SharedPreferences.setMockInitialValues({
      'cj.bookmarks.v1': jsonEncode(saved),
    });
    final app = AppState(localRepo(), DateTime(2026, 12, 1));
    await app.init();
    expect(app.bookmarks.map((b) => b.key), keyAliases.map((a) => a.newKey));
    for (final b in app.bookmarks) {
      expect(app.entries[b.key], isNotNull, reason: '${b.key} 공고 연결');
      expect(b.detailUrl, startsWith('https://www.i-sh.co.kr/'));
    }
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('cj.keyAliasApplied.v1'), keyAliasVersion);
    final stored = (jsonDecode(prefs.getString('cj.bookmarks.v1')!) as List)
        .map((m) => (m as Map)['key']);
    expect(stored, keyAliases.map((a) => a.newKey));

    // 두 번째 시작: 이전 키를 다시 넣어도(적용 버전 기록됨) 바꾸지 않는다
    await prefs.setString('cj.bookmarks.v1', jsonEncode(saved));
    final app2 = AppState(localRepo(), DateTime(2026, 12, 1));
    await app2.init();
    expect(app2.bookmarks.map((b) => b.key), keyAliases.map((a) => a.oldKey));
  });
}
