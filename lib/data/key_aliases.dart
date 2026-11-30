// 공고 키 변경 대응: 이전 키로 저장된 관심 공고(책갈피)를 새 키로 한 번만 바꾼다.
//
// 2026-12-01 SH(서울주거포털) 공고 식별자 변경: 포털 게시판 순번(바뀔 수 있음) → SH 본사 게시판 글번호(바뀌지 않음).
// 공개 데이터에 있던 SH 공고 4건의 이전 키 → 새 키. 제목·원문 링크(SH 본사 게시글)도 함께 갱신한다.
// 변환은 이 브라우저의 로컬 저장소 안에서만 일어난다(서버로 보내지 않음).
import 'filters.dart';

/// 대응표 버전. 표를 바꾸면 올린다(이미 적용한 버전은 다시 적용하지 않음).
const keyAliasVersion = 1;

class KeyAlias {
  final String oldKey, newKey, title, detailUrl;
  const KeyAlias(this.oldKey, this.newKey, this.title, this.detailUrl);
}

const _ishUrl =
    'https://www.i-sh.co.kr/main/lay2/program/S1T294C295/www/brd/m_241/view.do?seq=';

const keyAliases = [
  KeyAlias(
    'SH_PORTAL:16',
    'SH_PORTAL:ish-309467',
    '제51차 장기전세주택 입주자 모집공고(2026.08.31.공고)',
    '${_ishUrl}309467',
  ),
  KeyAlias(
    'SH_PORTAL:21',
    'SH_PORTAL:ish-308944',
    '제8차 장기전세주택2(미리내집) 입주자 모집 공고(2026. 8. 21.)',
    '${_ishUrl}308944',
  ),
  KeyAlias(
    'SH_PORTAL:48',
    'SH_PORTAL:ish-303557',
    '제50차 장기전세주택 입주자 모집공고(2026.04.27.공고)',
    '${_ishUrl}303557',
  ),
  KeyAlias(
    'SH_PORTAL:49',
    'SH_PORTAL:ish-303480',
    '제7차 장기전세주택2(미리내집) 입주자 모집 공고(2026.4.24)',
    '${_ishUrl}303480',
  ),
];

/// 책갈피 키 변환. [appliedVersion]이 [keyAliasVersion] 이상이면 그대로 돌려준다(중복 실행 방지).
/// - 이전 키 → 새 키, 제목·원문 링크는 표 값으로 갱신(저장 시각·출처·지역·유형 유지)
/// - 같은 공고(새 키)가 이미 있으면 하나로 합친다(먼저 나온 것 유지, 더 이른 저장 시각)
/// - 표에 없는 책갈피와 순서는 그대로
({List<Bookmark> bookmarks, int converted, int merged, bool skipped})
migrateBookmarkKeys(
  List<Bookmark> bookmarks, {
  required int appliedVersion,
  List<KeyAlias> aliases = keyAliases,
}) {
  if (appliedVersion >= keyAliasVersion) {
    return (bookmarks: bookmarks, converted: 0, merged: 0, skipped: true);
  }
  final byOld = {for (final a in aliases) a.oldKey: a};
  final target = [for (final b in bookmarks) byOld[b.key]?.newKey ?? b.key];
  final firstAt = <String, int>{};
  for (var i = 0; i < bookmarks.length; i++) {
    firstAt.putIfAbsent(target[i], () => i);
  }
  // 합칠 때 남길 저장 시각(같은 공고 중 가장 이른 것)
  final earliest = <String, DateTime>{};
  for (var i = 0; i < bookmarks.length; i++) {
    final t = earliest[target[i]];
    if (t == null || bookmarks[i].savedAt.isBefore(t)) {
      earliest[target[i]] = bookmarks[i].savedAt;
    }
  }
  final out = <Bookmark>[];
  var converted = 0, merged = 0;
  for (var i = 0; i < bookmarks.length; i++) {
    if (firstAt[target[i]] != i) {
      merged++;
      continue;
    }
    final b = bookmarks[i];
    final a = byOld[b.key];
    if (a != null) converted++;
    final saved = earliest[target[i]]!;
    if (a == null && saved == b.savedAt) {
      out.add(b);
      continue;
    }
    out.add(
      Bookmark(
        key: a?.newKey ?? b.key,
        title: a?.title ?? b.title,
        source: b.source,
        region: b.region,
        supplyType: b.supplyType,
        detailUrl: a?.detailUrl ?? b.detailUrl,
        savedAt: saved,
      ),
    );
  }
  return (bookmarks: out, converted: converted, merged: merged, skipped: false);
}
