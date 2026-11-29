// 간략 보기: 공고 하나의 필수 정보를 한 화면에 요약한다(유형·지역·기관·주요 일정·입주 예정·유형 일반 조건).
// 분양가·임대료 같은 금액은 공개 데이터에 수집하지 않으므로 '원문에서 확인'으로 안내한다(임의로 만들지 않음).
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/housing_guide.dart';
import '../data/models.dart';
import 'common.dart';
import 'detail_sheet.dart';
import 'guide_page.dart' show showTypeGuide;
import 'labels.dart';

Future<void> showBrief(BuildContext context, AppState app, AnnSummary ann) {
  final body = _BriefBody(app: app, ann: ann);
  if (isWide(context)) {
    return showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
          child: body,
        ),
      ),
    );
  }
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (_) => FractionallySizedBox(heightFactor: 0.85, child: body),
  );
}

const _applyTypes = {'APPLY', 'SPECIAL', 'RANK1', 'RANK2', 'RANK3', 'GENERAL'};

String _md(String d) {
  if (d.length == 7) {
    return '${d.substring(0, 4)}년 ${int.parse(d.substring(5))}월';
  }
  // 올해가 아니면 연도를 붙인다(예: 2027.3.25(목))
  return d.substring(0, 4) == '${DateTime.now().year}'
      ? shortDate(d)
      : '${d.substring(0, 4)}.${shortDate(d)}';
}

/// 같은 종류 일정들의 전체 기간(가장 이른 시작 ~ 가장 늦은 끝)
String? _span(List<DetailEvent> evs) {
  if (evs.isEmpty) return null;
  final s = evs
      .map((e) => e.start)
      .reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
  final e = evs
      .map((e) => e.end ?? e.start)
      .reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
  return s == e ? _md(s) : '${_md(s)} ~ ${_md(e)}';
}

class _BriefBody extends StatelessWidget {
  final AppState app;
  final AnnSummary ann;
  const _BriefBody({required this.app, required this.ann});

  @override
  Widget build(BuildContext context) => FutureBuilder<AnnDetail?>(
    future: app.repo.detail(ann),
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final d = snap.data;
      final entry = app.entries[ann.key];
      final type = d?.supplyType ?? ann.supplyType;
      final fam = familyOf(type);
      final evs = d?.events ?? const <DetailEvent>[];
      List<DetailEvent> of(Set<String> t) =>
          evs.where((e) => t.contains(e.type)).toList();
      final apply =
          _span(of(_applyTypes)) ??
          (entry?.applyStart == null
              ? null
              : _span([
                  DetailEvent(
                    entry!.applyStart!,
                    '',
                    entry.applyStart!,
                    entry.applyEnd,
                    null,
                    null,
                    null,
                    null,
                    null,
                    false,
                  ),
                ]));
      final moveIn = {
        for (final e in of({'MOVE_IN'})) _md(e.start),
      }.join(', ');
      final guide = type == null ? null : typeGuide[type];
      final ds = entry == null ? null : displayState(entry, app.today);
      final rows = <(String, String)>[
        (
          '유형',
          [
            supplyTypeName[type] ?? type ?? '미상',
            if (fam != null)
              '${familyName[fam]} · ${categoryName[categoryOfFamily(fam)]}',
          ].join('  ·  '),
        ),
        (
          '지역',
          d?.regionRaw != null &&
                  d!.regionRaw != (entry?.region ?? d.regionNormalized)
              ? '${entry?.region ?? d.regionNormalized ?? '-'} (원문: ${d.regionRaw})'
              : entry?.region ?? d?.regionNormalized ?? ann.region ?? '미확인',
        ),
        (
          '공급기관',
          '${d?.organization ?? entry?.organization ?? '-'}  ·  출처 ${sourceName[ann.source] ?? ann.source}',
        ),
        if (d?.noticeDate ?? entry?.noticeDate case final n?) ('모집공고', _md(n)),
        if (apply != null) ('청약 접수', apply),
        if (_span(of({'DOC_TARGET_ANNOUNCE', 'DOCS'})) case final v?) ('서류', v),
        if (_span(of({'WINNER'})) case final v?) ('당첨자 발표', v),
        if (_span(of({'CONTRACT'})) case final v?) ('계약', v),
        if (moveIn.isNotEmpty) ('입주 예정', moveIn),
        ('금액', '공개 데이터에 없어요 · 분양가·임대료는 원문 공고에서 확인하세요'),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (ds != null) ...[
                            stateTag(ds),
                            const SizedBox(width: 6),
                          ],
                          SupplyBadge(type),
                          if (ann.status == 'CORRECTION') ...[
                            const SizedBox(width: 6),
                            correctionTag,
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        d?.title ?? ann.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '닫기',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              children: [
                for (final (k, v) in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 84,
                          child: Text(
                            k,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            v,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: k == '금액'
                                  ? AppColors.muted
                                  : AppColors.text,
                              fontWeight: k == '청약 접수' || k == '당첨자 발표'
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (guide != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${supplyTypeName[type] ?? type} 일반 조건',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final it in guide.items.take(2))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${it.label}  ',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(text: it.text),
                                ],
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.text,
                                height: 1.4,
                              ),
                            ),
                          ),
                        TextButton(
                          onPressed: () => showTypeGuide(
                            context,
                            type!,
                            app.entries.values
                                .where(
                                  (e) =>
                                      e.supplyType == type &&
                                      e.state != 'ARCHIVED',
                                )
                                .length,
                          ),
                          child: const Text('조건 자세히 보기'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      showDetail(context, app.repo, ann, app: app);
                    },
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: const Text('상세'),
                  ),
                ),
                const SizedBox(width: 8),
                if ((d?.detailUrl ?? entry?.detailUrl) case final url?
                    when url.isNotEmpty)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(url),
                        webOnlyWindowName: '_blank',
                      ),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('원문 공고'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
