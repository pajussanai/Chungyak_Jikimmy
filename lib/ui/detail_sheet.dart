// 공고 상세: 상세 JSON(ann/…)을 불러와 기본 정보, 전체 일정, 과거 입주월(공고 속성), 원문 링크를 보여 준다.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../data/repository.dart';
import 'common.dart' show BookmarkButton;
import 'event_list.dart' show Tag;
import 'labels.dart';

Future<void> showDetail(
  BuildContext context,
  CalendarRepository repo,
  AnnSummary ann, {
  AppState? app,
}) {
  final wide = MediaQuery.sizeOf(context).width >= 900;
  final body = DetailView(repo: repo, ann: ann, app: app);
  if (wide) {
    return showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.ivory,
        insetPadding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
          child: body,
        ),
      ),
    );
  }
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.ivory,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (_) => FractionallySizedBox(heightFactor: 0.9, child: body),
  );
}

class DetailView extends StatelessWidget {
  final CalendarRepository repo;
  final AnnSummary ann;
  final AppState? app; // 있으면 관심 공고 저장 버튼을 보여 준다
  const DetailView({
    super.key,
    required this.repo,
    required this.ann,
    this.app,
  });

  Widget? _bookmark(String? detailUrl, String? region) => app == null
      ? null
      : BookmarkButton(
          app: app!,
          annKey: ann.key,
          title: ann.title,
          source: ann.source,
          region: region ?? ann.region,
          supplyType: ann.supplyType,
          detailUrl: detailUrl,
        );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AnnDetail?>(
      future: repo.detail(ann),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snap.hasError && snap.data == null) {
          // 상세 파일이 없는 공고: 이력 전환된 공고면 이력의 최소 정보를 보여 준다
          return HistoryView(
            repo: repo,
            ann: ann,
            action: _bookmark(null, null),
          );
        }
        if (snap.hasError) {
          // 상세를 못 불러와도 달력 요약은 보여 준다
          return _Frame(
            title: ann.title,
            children: [
              Text(
                snap.hasError
                    ? '상세 정보를 불러오지 못했어요. (${snap.error})'
                    : '상세 정보가 없어요.',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          );
        }
        final d = snap.data!;
        final events = [...d.events]
          ..sort((a, b) => a.start.compareTo(b.start));
        return _Frame(
          title: d.title,
          action: _bookmark(d.detailUrl, d.regionNormalized),
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Tag(
                  sourceName[d.source] ?? d.source,
                  fg: AppColors.navy,
                  bg: AppColors.navySoft,
                ),
                if (d.status != null)
                  Tag(
                    statusName[d.status] ?? d.status!,
                    fg: AppColors.text,
                    bg: const Color(0xFFF1F1F1),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _Info('공급기관', d.organization),
            _Info(
              '공급유형',
              d.supplyType == null
                  ? null
                  : supplyTypeName[d.supplyType] ?? d.supplyType,
            ),
            _Info(
              '지역',
              [
                d.regionNormalized ?? '정규화 안 됨',
                if (d.regionRaw != null && d.regionRaw != d.regionNormalized)
                  '원문: ${d.regionRaw}',
              ].join('  ·  '),
            ),
            _Info('모집공고일', d.noticeDate),
            if (d.closeDate != null) _Info('공고 마감일', d.closeDate),
            const SizedBox(height: 16),
            const Text(
              '일정',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            if (events.isEmpty)
              const Text(
                '수집된 일정이 없어요.',
                style: TextStyle(color: AppColors.muted),
              ),
            for (final e in events) _DetailEventRow(e),
            if (d.moveInPast.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                '단지 입주 연월(공고일 이전, 달력 일정 아님)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                d.moveInPast
                    .map(
                      (m) =>
                          '${m['yearMonth']}${(m['subType'] ?? '').toString().isEmpty ? '' : ' (${m['subType']})'}',
                    )
                    .toSet()
                    .join(', '),
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 20),
            if (d.detailUrl != null && d.detailUrl!.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                  ),
                  onPressed: () => launchUrl(
                    Uri.parse(d.detailUrl!),
                    webOnlyWindowName: '_blank',
                  ),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('원문 공고 보기'),
                ),
              ),
            const SizedBox(height: 8),
            if (d.source == 'SH_PORTAL')
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  '※ 서울주거포털에서 수집한 정보입니다. 재게시 이용 조건은 확인되지 않았으며(서울시 사전 협의 필요), '
                  '공식 허가나 제휴를 받은 상태가 아닙니다.',
                  style: TextStyle(fontSize: 12, color: AppColors.warn),
                ),
              ),
            const Text(
              '※ 참고용 정보입니다. 신청 전 반드시 원문 공고를 확인하세요.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        );
      },
    );
  }
}

class _Frame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? action;
  const _Frame({required this.title, required this.children, this.action});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ),
            ?action,
            IconButton(
              tooltip: '닫기',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      const Divider(height: 1, color: AppColors.line),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: children,
        ),
      ),
    ],
  );
}

class _Info extends StatelessWidget {
  final String label;
  final String? value;
  const _Info(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(label, style: const TextStyle(color: AppColors.muted)),
        ),
        Expanded(
          child: Text(
            (value == null || value!.isEmpty) ? '—' : value!,
            style: const TextStyle(color: AppColors.text),
          ),
        ),
      ],
    ),
  );
}

class _DetailEventRow extends StatelessWidget {
  final DetailEvent e;
  const _DetailEventRow(this.e);
  @override
  Widget build(BuildContext context) {
    final name = e.displayLabel ?? detailTypeName[e.type] ?? e.type;
    final period = e.precision == 'MONTH'
        ? '${e.start}(월 단위)'
        : '${e.start}${e.startTime == null ? '' : ' ${e.startTime}'}${e.end == null ? '' : ' ~ ${e.end}${e.endTime == null ? '' : ' ${e.endTime}'}'}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              e.subType.isEmpty ? name : '$name · ${e.subType}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(period)),
          if (e.verification == 'UNVERIFIED')
            const Tag('원문 미확인', fg: AppColors.warn, bg: Color(0xFFFFF3E0)),
          if (e.hiddenInCalendar)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Tag('달력 미표시', fg: AppColors.muted, bg: Color(0xFFF1F1F1)),
            ),
        ],
      ),
    );
  }
}

/// 이력 공고(모집 종료 후 3개월 경과): 세부 일정은 정리되고 최소 정보만 남는다.
class HistoryView extends StatelessWidget {
  final CalendarRepository repo;
  final AnnSummary ann;
  final Widget? action;
  const HistoryView({
    super.key,
    required this.repo,
    required this.ann,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ListEntry?>(
      future: repo.historyEntry(ann.key),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final h = snap.data;
        if (h == null) {
          return _Frame(
            title: ann.title,
            children: const [
              Text('상세 정보가 없어요.', style: TextStyle(color: AppColors.muted)),
            ],
          );
        }
        String range(String? s, String? e) =>
            s == null ? '—' : (e == null || e == s ? s : '$s ~ $e');
        return _Frame(
          title: h.title,
          action: action,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Tag(
                  sourceName[h.source] ?? h.source,
                  fg: AppColors.navy,
                  bg: AppColors.navySoft,
                ),
                const Tag('이력', fg: AppColors.muted, bg: Color(0xFFF1F1F1)),
                if (h.status != null)
                  Tag(
                    statusName[h.status] ?? h.status!,
                    fg: AppColors.text,
                    bg: const Color(0xFFF1F1F1),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '모집 종료 후 3개월이 지나 세부 일정은 정리하고 주요 정보만 남긴 공고입니다.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            _Info('공급기관', h.organization),
            _Info(
              '공급유형',
              h.supplyType == null
                  ? null
                  : supplyTypeName[h.supplyType] ?? h.supplyType,
            ),
            _Info('지역', h.region),
            _Info('모집공고일', h.noticeDate),
            _Info('신청 기간', range(h.applyStart, h.applyEnd)),
            if (h.winnerDate != null) _Info('당첨자 발표', h.winnerDate),
            _Info('마지막 일정', h.lastDate),
            const SizedBox(height: 20),
            if (h.detailUrl != null && h.detailUrl!.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                  ),
                  onPressed: () => launchUrl(
                    Uri.parse(h.detailUrl!),
                    webOnlyWindowName: '_blank',
                  ),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('원문 공고 보기'),
                ),
              ),
            const SizedBox(height: 8),
            if (h.source == 'SH_PORTAL')
              const Text(
                '※ 서울주거포털에서 수집한 정보입니다. 재게시 이용 조건은 확인되지 않았으며(서울시 사전 협의 필요), '
                '공식 허가나 제휴를 받은 상태가 아닙니다.',
                style: TextStyle(fontSize: 12, color: AppColors.warn),
              ),
          ],
        );
      },
    );
  }
}
