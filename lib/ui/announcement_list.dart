// 통합 공고 목록: 달력과 같은 공고 데이터(list/active)를 출처·상태·검색어로 보여 준다.
// 일정이 아직 없는 공고(일정 미정)도 포함한다. 이력 공고(모집 종료 3개월 경과)는 아래에서 따로 펼쳐 본다.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models.dart';
import '../data/repository.dart';
import 'detail_sheet.dart';
import 'event_list.dart' show Tag;
import 'labels.dart';

const stateName = {
  'APPLYING': '접수 중',
  'UPCOMING': '예정',
  'OPEN': '진행 중',
  'UNSCHEDULED': '일정 미정',
  'CLOSED': '종료',
  'ARCHIVED': '이력',
};

/// 화면용 상태: 접수 기간이 오늘(데이터 기준일)에 걸치면 '접수 중'
String displayState(ListEntry e) => e.applying ? 'APPLYING' : e.state;

const _stateColor = {
  'APPLYING': Color(0xFF1B2A4A),
  'UPCOMING': Color(0xFF0F766E),
  'OPEN': Color(0xFF2E5AAC),
  'UNSCHEDULED': Color(0xFFB45309),
  'CLOSED': Color(0xFF6B6F76),
  'ARCHIVED': Color(0xFF6B6F76),
};

String _md(String d) {
  if (d.length == 7) {
    return '${d.substring(0, 4)}.${int.parse(d.substring(5))}월';
  }
  return shortDate(d);
}

/// 신청 기간 또는 주요 일정 한 줄
String scheduleText(ListEntry e) {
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
  if (n != null && !(e.applying && applyTypeNames.contains(n['type']))) {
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
  final CalendarRepository repo;
  final DataStatus? status;
  const AnnouncementList({super.key, required this.repo, this.status});

  @override
  State<AnnouncementList> createState() => _AnnouncementListState();
}

class _AnnouncementListState extends State<AnnouncementList> {
  late final Future<List<ListEntry>> _future = widget.repo.list('active');
  String? source; // null = 전체
  String? state; // null = 전체, displayState 값
  String query = '';
  bool showHistory = false;

  static const _order = {
    'APPLYING': 0,
    'OPEN': 1,
    'UPCOMING': 2,
    'UNSCHEDULED': 3,
    'CLOSED': 4,
  };

  int _cmp(ListEntry a, ListEntry b) {
    final s = _order[displayState(a)]!.compareTo(_order[displayState(b)]!);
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
    if (source != null && e.source != source) return false;
    if (state != null && displayState(e) != state) return false;
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return [
      e.title,
      e.organization ?? '',
      e.region ?? '',
    ].any((s) => s.toLowerCase().contains(q));
  }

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
        final counts = <String, int>{};
        for (final e in all.where(
          (e) => source == null || e.source == source,
        )) {
          counts[displayState(e)] = (counts[displayState(e)] ?? 0) + 1;
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                TextField(
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.search),
                    hintText: '공고명·기관·지역 검색',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  onChanged: (v) => setState(() => query = v.trim()),
                ),
                const SizedBox(height: 8),
                _Chips(
                  options: {
                    null: '전체 출처',
                    for (final s in sourceName.keys) s: sourceName[s]!,
                  },
                  selected: source,
                  onSelect: (v) => setState(() => source = v),
                ),
                _Chips(
                  options: {
                    null: '전체 ${counts.values.fold(0, (a, b) => a + b)}',
                    for (final s in _order.keys)
                      s: '${stateName[s]} ${counts[s] ?? 0}',
                  },
                  selected: state,
                  onSelect: (v) => setState(() => state = v),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                  child: Text(
                    '공고 ${rows.length}건 · 접수 중·진행 중·예정·일정 미정·종료 3개월 이내 공고',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      '조건에 맞는 공고가 없어요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                for (final e in rows)
                  AnnouncementCard(
                    entry: e,
                    status: widget.status,
                    onOpen: () async {
                      final s = await widget.repo.summaryOf(e);
                      if (context.mounted) showDetail(context, widget.repo, s);
                    },
                  ),
                const SizedBox(height: 8),
                _HistorySection(repo: widget.repo, status: widget.status),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Chips extends StatelessWidget {
  final Map<String?, String> options;
  final String? selected;
  final ValueChanged<String?> onSelect;
  const _Chips({
    required this.options,
    required this.selected,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final MapEntry(:key, :value) in options.entries)
          ChoiceChip(
            label: Text(value, style: const TextStyle(fontSize: 12)),
            selected: selected == key,
            visualDensity: VisualDensity.compact,
            selectedColor: AppColors.navySoft,
            onSelected: (_) => onSelect(key),
          ),
      ],
    ),
  );
}

class AnnouncementCard extends StatelessWidget {
  final ListEntry entry;
  final DataStatus? status;
  final VoidCallback? onOpen; // null이면 상세 없음(이력)
  const AnnouncementCard({
    super.key,
    required this.entry,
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
    final ds = displayState(e);
    final color = _stateColor[ds]!;
    final meta = [
      e.organization,
      e.region,
      if (e.supplyType != null) supplyTypeName[e.supplyType] ?? e.supplyType,
    ].whereType<String>().where((s) => s.isNotEmpty).join('  ·  ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Tag(stateName[ds]!, fg: Colors.white, bg: color),
                  Tag(
                    sourceName[e.source] ?? e.source,
                    fg: AppColors.navy,
                    bg: AppColors.navySoft,
                  ),
                  if (e.isNew)
                    const Tag(
                      '신규',
                      fg: Color(0xFF0F766E),
                      bg: Color(0xFFE6F4F1),
                    ),
                  if (e.status == 'CORRECTION')
                    const Tag(
                      '정정',
                      fg: AppColors.sunday,
                      bg: Color(0xFFFDECEA),
                    ),
                  if (e.status == 'CANCELLED' || e.status == 'CANCEL_SUSPECTED')
                    Tag(
                      statusName[e.status]!,
                      fg: AppColors.sunday,
                      bg: const Color(0xFFFDECEA),
                    ),
                  if (!e.onCalendar && e.state != 'ARCHIVED')
                    const Tag(
                      '달력 일정 없음',
                      fg: AppColors.muted,
                      bg: Color(0xFFF1F1F1),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                e.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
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
                    : scheduleText(e),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _seen(),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  if (e.detailUrl != null && e.detailUrl!.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => launchUrl(
                        Uri.parse(e.detailUrl!),
                        webOnlyWindowName: '_blank',
                      ),
                      icon: const Icon(Icons.open_in_new, size: 16),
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
  final CalendarRepository repo;
  final DataStatus? status;
  const _HistorySection({required this.repo, this.status});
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
            final f = widget.repo.list('history');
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
                      status: widget.status,
                      onOpen: () async {
                        final s = await widget.repo.summaryOf(e);
                        if (context.mounted) {
                          showDetail(context, widget.repo, s);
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
