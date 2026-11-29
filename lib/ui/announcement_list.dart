// 공고 탐색: 전체 공고(list/active)를 검색·필터로 찾는다. 캘린더의 즐겨찾기 필터와 따로 동작한다.
// 일정이 아직 없는 공고(일정 미정)도 포함한다. 이력 공고(모집 종료 3개월 경과)는 아래에서 따로 펼쳐 본다.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/filters.dart';
import '../data/models.dart';
import '../data/repository.dart';
import 'brief_sheet.dart';
import 'common.dart';
import 'detail_sheet.dart';
import 'event_list.dart' show Tag;
import 'filter_sheet.dart';
import 'labels.dart';

String _md(String d) {
  if (d.length == 7) {
    return '${d.substring(0, 4)}.${int.parse(d.substring(5))}월';
  }
  return shortDate(d);
}

/// 신청 기간 또는 주요 일정 한 줄
String scheduleText(ListEntry e, String today) {
  final applying = displayState(e, today) == 'APPLYING';
  if (e.state == 'UNSCHEDULED') return '일정 미정 · 일정이 발표되면 갱신됩니다';
  final parts = <String>[];
  if (e.applyStart != null) {
    parts.add(
      e.applyEnd == null || e.applyEnd == e.applyStart
          ? '신청 ${_md(e.applyStart!)}'
          : '신청 ${_md(e.applyStart!)} ~ ${_md(e.applyEnd!)}',
    );
  }
  final n = e.next;
  if (n != null && !(applying && applyTypeNames.contains(n['type']))) {
    final name =
        n['label'] ??
        (n['type'] == 'OTHER' && n['subType'] != null
            ? n['subType']
            : detailTypeName[n['type']] ?? n['type']);
    parts.add('다음: $name ${_md('${n['start']}')}');
  }
  if (parts.isEmpty && e.lastDate != null) {
    parts.add('마지막 일정 ${_md(e.lastDate!)}');
  }
  return parts.join('  ·  ');
}

const applyTypeNames = {
  'APPLY',
  'SPECIAL',
  'RANK1',
  'RANK2',
  'RANK3',
  'GENERAL',
};

class AnnouncementList extends StatefulWidget {
  final AppState app;
  final DataStatus? status;
  const AnnouncementList({super.key, required this.app, this.status});

  @override
  State<AnnouncementList> createState() => _AnnouncementListState();
}

class _AnnouncementListState extends State<AnnouncementList> {
  CalendarRepository get repo => widget.app.repo;
  late final Future<List<ListEntry>> _future = repo.list('active');
  FilterSpec filter = FilterSpec.all; // 탐색 전용(캘린더 필터와 별개, 저장하지 않음)
  String query = '';

  static const _order = {
    'APPLYING': 0,
    'APPLY_UPCOMING': 1,
    'UPCOMING': 2,
    'APPLY_CLOSED': 3,
    'OPEN': 4,
    'UNSCHEDULED': 5,
    'CLOSED': 6,
  };

  int _cmp(ListEntry a, ListEntry b) {
    final t = widget.app.today;
    final s = (_order[displayState(a, t)] ?? 9).compareTo(
      _order[displayState(b, t)] ?? 9,
    );
    if (s != 0) return s;
    if (a.isNew != b.isNew) return a.isNew ? -1 : 1;
    // 종료는 최근 종료 순, 나머지는 다음 일정이 이른 순
    if (a.state == 'CLOSED') {
      return (b.lastDate ?? '').compareTo(a.lastDate ?? '');
    }
    final an = '${a.next?['start'] ?? a.applyStart ?? '9999'}';
    final bn = '${b.next?['start'] ?? b.applyStart ?? '9999'}';
    final c = an.compareTo(bn);
    return c != 0 ? c : a.title.compareTo(b.title);
  }

  bool _match(ListEntry e) {
    if (!filter.matchesEntry(e, widget.app.today)) return false;
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return [
      e.title,
      e.organization ?? '',
      e.region ?? '',
    ].any((s) => s.toLowerCase().contains(q));
  }

  Map<String, int> _counts(List<ListEntry> all, String? Function(ListEntry) k) {
    final m = <String, int>{};
    for (final e in all) {
      final v = k(e);
      if (v != null) m[v] = (m[v] ?? 0) + 1;
    }
    return m;
  }

  void _toggleStatus(String s) => setState(() {
    final st = {...filter.statuses};
    st.contains(s) ? st.remove(s) : st.add(s);
    filter = filter.copyWith(statuses: st);
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ListEntry>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Text(
              '공고 목록을 불러오지 못했어요. (${snap.error})',
              style: const TextStyle(color: AppColors.muted),
            ),
          );
        }
        final all = snap.data!;
        final rows = all.where(_match).toList()..sort(_cmp);
        final present = _counts(all, (e) => e.supplyType).keys.toSet();
        final active = filter != FilterSpec.all;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              children: [
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: '공고명·기관·지역 검색',
                  ),
                  onChanged: (v) => setState(() => query = v.trim()),
                ),
                const SizedBox(height: 10),
                // 필터 버튼·빠른 조건: 한 줄(넘치면 가로로 밀어 보기)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 6,
                    children: [
                      FilledButton.icon(
                        onPressed: () async {
                          final r = await showFilterSheet(
                            context,
                            initial: filter,
                            mode: FilterMode.explore,
                            regionCounts: _counts(
                              all,
                              (e) => e.region ?? '(미확인)',
                            ),
                            supplyCounts: _counts(all, (e) => e.supplyType),
                            count: (f) => all
                                .where(
                                  (e) => f.matchesEntry(e, widget.app.today),
                                )
                                .length,
                          );
                          if (r != null) setState(() => filter = r);
                        },
                        icon: const Icon(Icons.tune, size: 18),
                        label: Text(active ? '필터 · 적용 중' : '필터'),
                      ),
                      for (final s in const [
                        'APPLY_UPCOMING',
                        'APPLYING',
                        'CORRECTION',
                      ])
                        FilterChip(
                          label: Text(statusOptionName[s]!),
                          selected: filter.statuses.contains(s),
                          onSelected: (_) => _toggleStatus(s),
                        ),
                      if (active)
                        TextButton(
                          onPressed: () =>
                              setState(() => filter = FilterSpec.all),
                          child: const Text('필터 초기화'),
                        ),
                    ],
                  ),
                ),
                if (active)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      [
                        regionSummary(filter),
                        housingSummary(filter, present),
                        sourceSummary(filter),
                        if (filter.statuses.isNotEmpty)
                          filter.statuses
                              .map((s) => statusOptionName[s]!)
                              .join('·'),
                      ].join('  ·  '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                  child: Text(
                    '공고 ${rows.length}건 / 전체 ${all.length}건 · 접수 중·진행 중·예정·일정 미정·종료 3개월 이내',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                if (rows.isEmpty)
                  EmptyNotice(
                    icon: Icons.search_off,
                    text: '조건에 맞는 공고가 없어요.',
                    action: TextButton(
                      onPressed: () => setState(() => filter = FilterSpec.all),
                      child: const Text('필터 초기화'),
                    ),
                  ),
                for (final e in rows)
                  AnnouncementCard(
                    entry: e,
                    app: widget.app,
                    status: widget.status,
                    onOpen: () async {
                      final s = await repo.summaryOf(e);
                      if (context.mounted) {
                        showDetail(context, repo, s, app: widget.app);
                      }
                    },
                  ),
                const SizedBox(height: 8),
                _HistorySection(app: widget.app, status: widget.status),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  final ListEntry entry;
  final AppState? app; // 있으면 관심 공고 저장 버튼
  final DataStatus? status;
  final VoidCallback? onOpen; // null이면 상세 없음(이력)
  const AnnouncementCard({
    super.key,
    required this.entry,
    this.app,
    this.status,
    this.onOpen,
  });

  String _seen() {
    final t = entry.lastSeenAt != null
        ? DateTime.tryParse(entry.lastSeenAt!)
        : null;
    final k = (t ?? status?.collectionFinishedAt)?.toUtc().add(
      t == null ? Duration.zero : const Duration(hours: 9),
    );
    if (k == null) return '';
    final s =
        '${k.year}.${two(k.month)}.${two(k.day)} ${two(k.hour)}:${two(k.minute)}';
    return t != null ? '마지막 확인 $s' : '데이터 기준 $s';
  }

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final today = app?.today ?? ymdOf(DateTime.now());
    final ds = displayState(e, today);
    final meta = [
      e.region ?? '지역 미확인',
      if (e.organization != null && e.organization != sourceName[e.source])
        e.organization,
      '출처 ${sourceName[e.source] ?? e.source}',
    ].whereType<String>().where((s) => s.isNotEmpty).join('  ·  ');
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          stateTag(ds),
                          SupplyBadge(e.supplyType),
                          if (e.isNew) newTag,
                          if (e.status == 'CORRECTION') correctionTag,
                          if (e.status == 'CANCELLED' ||
                              e.status == 'CANCEL_SUSPECTED')
                            Tag(
                              statusName[e.status]!,
                              fg: Colors.white,
                              bg: const Color(0xFFB91C1C),
                            ),
                          if (!e.onCalendar && e.state != 'ARCHIVED')
                            const Tag(
                              '달력 일정 없음',
                              fg: Color(0xFF374151),
                              bg: Color(0xFFF3F4F6),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (app != null)
                    BookmarkButton(
                      app: app!,
                      annKey: e.key,
                      title: e.title,
                      source: e.source,
                      region: e.region,
                      supplyType: e.supplyType,
                      detailUrl: e.detailUrl,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                e.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                  height: 1.35,
                ),
              ),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  meta,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
              const SizedBox(height: 3),
              Text(
                e.state == 'ARCHIVED'
                    ? [
                        if (e.applyStart != null)
                          '신청 ${_md(e.applyStart!)}${e.applyEnd != null && e.applyEnd != e.applyStart ? ' ~ ${_md(e.applyEnd!)}' : ''}',
                        if (e.lastDate != null) '마지막 일정 ${_md(e.lastDate!)}',
                      ].join('  ·  ')
                    : scheduleText(e, today),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _seen(),
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ),
              // 상세 · 간략 · 원문(한 줄, 오른쪽 정렬)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onOpen != null)
                    TextButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.description_outlined, size: 17),
                      label: const Text('상세'),
                    ),
                  if (app != null)
                    TextButton.icon(
                      onPressed: () async {
                        final s = await app!.repo.summaryOf(e);
                        if (context.mounted) showBrief(context, app!, s);
                      },
                      icon: const Icon(Icons.summarize_outlined, size: 17),
                      label: const Text('간략'),
                    ),
                  if (e.detailUrl != null && e.detailUrl!.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(e.detailUrl!),
                        webOnlyWindowName: '_blank',
                      ),
                      icon: const Icon(Icons.open_in_new, size: 17),
                      label: const Text('원문'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 이력 공고(모집 종료 후 3개월 경과): 펼칠 때 불러온다.
class _HistorySection extends StatefulWidget {
  final AppState app;
  final DataStatus? status;
  const _HistorySection({required this.app, this.status});
  @override
  State<_HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<_HistorySection> {
  Future<List<ListEntry>>? _future;
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        title: const Text(
          '지난 공고(이력)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        subtitle: const Text(
          '모집 종료 후 3개월이 지난 공고 · 주요 정보만 보관',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        onExpansionChanged: (open) {
          if (open && _future == null) {
            final f = widget.app.repo.list('history');
            setState(() {
              _future = f;
            });
          }
        },
        children: [
          FutureBuilder<List<ListEntry>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final rows = [
                ...?snap.data,
              ]..sort((a, b) => (b.lastDate ?? '').compareTo(a.lastDate ?? ''));
              if (rows.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    '이력 공고가 없어요.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                );
              }
              return Column(
                children: [
                  for (final e in rows)
                    AnnouncementCard(
                      entry: e,
                      app: widget.app,
                      status: widget.status,
                      onOpen: () async {
                        final s = await widget.app.repo.summaryOf(e);
                        if (context.mounted) {
                          showDetail(
                            context,
                            widget.app.repo,
                            s,
                            app: widget.app,
                          );
                        }
                      },
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
