// 즐겨찾기: 저장한 필터 조합(적용·이름 수정·삭제·순서 변경)과 관심 공고(북마크) 목록.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/filters.dart';
import '../data/models.dart';
import 'brief_sheet.dart';
import 'common.dart';
import 'detail_sheet.dart';
import 'event_list.dart' show Tag;
import 'filter_sheet.dart';
import 'labels.dart';

class FavoritesPage extends StatelessWidget {
  final AppState app;
  final VoidCallback onApplied; // 적용 후 캘린더로 이동
  const FavoritesPage({super.key, required this.app, required this.onApplied});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final present = {
        for (final e in app.entries.values)
          if (e.supplyType != null) e.supplyType!,
      };
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            children: [
              _Heading(
                icon: Icons.star_outline_rounded,
                title: '즐겨찾기 필터',
                count: app.favorites.length,
                note: '마지막으로 적용한 필터로 다음 접속 때 캘린더가 시작돼요. 이 브라우저에만 저장돼요.',
              ),
              if (app.favorites.isEmpty)
                const Card(
                  child: EmptyNotice(
                    icon: Icons.star_outline_rounded,
                    text: '저장한 필터가 없어요.\n캘린더에서 필터를 고른 뒤 ☆ 버튼을 누르면 이름을 붙여 저장할 수 있어요.',
                  ),
                ),
              for (final (i, f) in app.favorites.indexed)
                _FilterCard(
                  app: app,
                  fav: f,
                  present: present,
                  first: i == 0,
                  last: i == app.favorites.length - 1,
                  index: i,
                  onApply: () {
                    app.applyFavorite(f.id);
                    onApplied();
                  },
                ),
              const SizedBox(height: 20),
              _Heading(
                icon: Icons.bookmark_border,
                title: '관심 공고',
                count: app.bookmarks.length,
                note: '공고 카드의 북마크 버튼으로 저장해요. 공고가 지난 공고(이력)로 옮겨져도 목록에 남아요.',
              ),
              if (app.bookmarks.isEmpty)
                const Card(
                  child: EmptyNotice(
                    icon: Icons.bookmark_border,
                    text: '저장한 관심 공고가 없어요.',
                  ),
                ),
              for (final b in app.bookmarks) _BookmarkCard(app: app, b: b),
            ],
          ),
        ),
      );
    },
  );
}

class _Heading extends StatelessWidget {
  final IconData icon;
  final String title, note;
  final int count;
  const _Heading({
    required this.icon,
    required this.title,
    required this.count,
    required this.note,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.navy),
            const SizedBox(width: 6),
            Text(
              '$title $count',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          note,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    ),
  );
}

class _FilterCard extends StatelessWidget {
  final AppState app;
  final SavedFilter fav;
  final Set<String> present;
  final bool first, last;
  final int index;
  final VoidCallback onApply;
  const _FilterCard({
    required this.app,
    required this.fav,
    required this.present,
    required this.first,
    required this.last,
    required this.index,
    required this.onApply,
  });

  Future<void> _rename(BuildContext context) async {
    final ctrl = TextEditingController(text: fav.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('이름 수정'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(labelText: '이름'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('저장'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || !context.mounted) return;
    final r = app.renameFavorite(fav.id, name);
    if (r != SaveResult.saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            r == SaveResult.duplicateName
                ? '같은 이름의 즐겨찾기가 있어요.'
                : '이름을 입력해 주세요.',
          ),
        ),
      );
    }
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('즐겨찾기 삭제'),
        content: Text('"${fav.name}"을(를) 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok == true) app.deleteFavorite(fav.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = fav.spec;
    final active = fav.id == app.activeFavoriteId;
    Widget line(IconData icon, String t) => Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              t,
              style: const TextStyle(fontSize: 13, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: active ? AppColors.navy : AppColors.line,
          width: active ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  active ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: const Color(0xFFD9A400),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    fav.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (active)
                  const Tag('적용 중', fg: Colors.white, bg: AppColors.navy),
                PopupMenuButton<String>(
                  tooltip: '더 보기',
                  onSelected: (v) => switch (v) {
                    'rename' => _rename(context),
                    'delete' => _delete(context),
                    'up' => app.moveFavorite(index, index - 1),
                    _ => app.moveFavorite(index, index + 2),
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'rename', child: Text('이름 수정')),
                    if (!first)
                      const PopupMenuItem(value: 'up', child: Text('위로 옮기기')),
                    if (!last)
                      const PopupMenuItem(
                        value: 'down',
                        child: Text('아래로 옮기기'),
                      ),
                    const PopupMenuItem(value: 'delete', child: Text('삭제')),
                  ],
                ),
              ],
            ),
            line(Icons.place_outlined, regionSummary(s)),
            line(Icons.home_work_outlined, housingSummary(s, present)),
            line(
              Icons.event_note_outlined,
              '${groupSummary(s)}${s.showPast ? '' : ' · 지난 일정 숨김'}',
            ),
            if (s.sources.isNotEmpty || s.statuses.isNotEmpty)
              line(
                Icons.filter_alt_outlined,
                [
                  if (s.sources.isNotEmpty) sourceSummary(s),
                  if (s.statuses.isNotEmpty)
                    s.statuses.map((x) => statusOptionName[x]!).join('·'),
                ].join(' · '),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  onPressed: onApply,
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: Text(active ? '캘린더에서 보기' : '적용하기'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _rename(context),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('이름 수정'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _delete(context),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('삭제'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BookmarkCard extends StatelessWidget {
  final AppState app;
  final Bookmark b;
  const _BookmarkCard({required this.app, required this.b});

  @override
  Widget build(BuildContext context) {
    final e = app.entries[b.key];
    final url = e?.detailUrl ?? b.detailUrl;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _open(context, e),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 6),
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
                          if (e != null)
                            stateTag(displayState(e, app.today))
                          else
                            const Tag(
                              '목록에 없음',
                              fg: Color(0xFF374151),
                              bg: Color(0xFFF3F4F6),
                            ),
                          SupplyBadge(e?.supplyType ?? b.supplyType),
                          sourceTag(b.source),
                        ],
                      ),
                    ),
                  ),
                  BookmarkButton(
                    app: app,
                    annKey: b.key,
                    title: b.title,
                    source: b.source,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10, top: 2),
                child: Text(
                  e?.title ?? b.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                [
                  e?.region ?? b.region ?? '지역 미확인',
                  if (e == null) '저장 당시 정보',
                ].join('  ·  '),
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _open(context, e),
                    icon: const Icon(Icons.description_outlined, size: 17),
                    label: const Text('상세'),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final s = e != null
                          ? await app.repo.summaryOf(e)
                          : AnnSummary(
                              b.key,
                              b.title,
                              b.source,
                              b.region,
                              b.supplyType,
                              null,
                              null,
                            );
                      if (context.mounted) showBrief(context, app, s);
                    },
                    icon: const Icon(Icons.summarize_outlined, size: 17),
                    label: const Text('간략'),
                  ),
                  if (url != null && url.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(url),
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

  Future<void> _open(BuildContext context, ListEntry? e) async {
    // 목록에 있으면 상세(또는 이력 정보), 없으면 저장 당시 요약으로 이력 조회를 시도한다
    final s = e != null
        ? await app.repo.summaryOf(e)
        : AnnSummary(
            b.key,
            b.title,
            b.source,
            b.region,
            b.supplyType,
            null,
            null,
          );
    if (context.mounted) showDetail(context, app.repo, s, app: app);
  }
}
