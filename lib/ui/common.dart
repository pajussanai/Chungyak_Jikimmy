// 공통 UI 조각: 로고 제목, 주택 유형 배지, 북마크 버튼, 빈 화면 안내.
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import 'event_list.dart' show Tag;
import 'labels.dart';

/// 화면 상단 로고 + 앱 이름
class AppTitle extends StatelessWidget {
  final String? subtitle;
  const AppTitle({super.key, this.subtitle});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(
          Icons.home_work_outlined,
          color: Colors.white,
          size: 19,
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '청약지키미',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
                height: 1.1,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// 공급유형 배지: 임대(블루·열쇠) / 분양(그린·건물) + 유형 이름
class SupplyBadge extends StatelessWidget {
  final String? supplyType;
  const SupplyBadge(this.supplyType, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = categoryOf(supplyType);
    final name = supplyType == null
        ? '유형 미상'
        : supplyTypeName[supplyType] ?? supplyType!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: categorySoft[c],
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(categoryIcon[c], size: 13, color: categoryColor[c]),
          const SizedBox(width: 3),
          Text(
            name,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: categoryColor[c],
            ),
          ),
        ],
      ),
    );
  }
}

/// 출처: 작은 보조 정보(중립 회색 라벨)
Tag sourceTag(String source) => Tag(
  sourceName[source] ?? source,
  fg: const Color(0xFF374151),
  bg: const Color(0xFFF3F4F6),
);

/// 공고 상태(화면용): 접수 기간이 오늘(데이터 기준일)에 걸치면 '접수 중'
const stateName = {
  'APPLYING': '접수 중',
  'UPCOMING': '예정',
  'OPEN': '진행 중',
  'UNSCHEDULED': '일정 미정',
  'CLOSED': '종료',
  'ARCHIVED': '이력',
};
String displayState(ListEntry e) => e.applying ? 'APPLYING' : e.state;

/// 상태 라벨 색(글자, 배경): 접수 중만 진한 블루 바탕으로 가장 눈에 띄게, 나머지는 의미별 절제된 색
const stateStyle = {
  'APPLYING': (Colors.white, AppColors.navy),
  'UPCOMING': (AppColors.navy, AppColors.navySoft),
  'OPEN': (Colors.white, Color(0xFF374151)),
  'UNSCHEDULED': (Color(0xFF9A3412), Color(0xFFFFEDD5)),
  'CLOSED': (Color(0xFF374151), Color(0xFFF3F4F6)),
  'ARCHIVED': (Color(0xFF374151), Color(0xFFF3F4F6)),
};

Tag stateTag(String ds) =>
    Tag(stateName[ds]!, fg: stateStyle[ds]!.$1, bg: stateStyle[ds]!.$2);

/// 정정·취소 라벨
const correctionTag = Tag('정정', fg: Color(0xFFB91C1C), bg: Color(0xFFFEE2E2));
const cancelTag = Tag('취소', fg: Color(0xFFB91C1C), bg: Color(0xFFFEE2E2));

/// 관심 공고 저장 버튼(북마크)
class BookmarkButton extends StatelessWidget {
  final AppState app;
  final String annKey, title, source;
  final String? region, supplyType, detailUrl;
  const BookmarkButton({
    super.key,
    required this.app,
    required this.annKey,
    required this.title,
    required this.source,
    this.region,
    this.supplyType,
    this.detailUrl,
  });
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final on = app.isBookmarked(annKey);
      return IconButton(
        tooltip: on ? '관심 공고에서 빼기' : '관심 공고로 저장',
        onPressed: () => app.toggleBookmark(
          key: annKey,
          title: title,
          source: source,
          region: region,
          supplyType: supplyType,
          detailUrl: detailUrl,
        ),
        icon: Icon(
          on ? Icons.bookmark : Icons.bookmark_border,
          color: on ? AppColors.navy : AppColors.muted,
        ),
      );
    },
  );
}

class EmptyNotice extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? action;
  const EmptyNotice({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
    child: Column(
      children: [
        Icon(icon, size: 32, color: AppColors.muted),
        const SizedBox(height: 8),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, height: 1.4),
        ),
        if (action != null) ...[const SizedBox(height: 10), action!],
      ],
    ),
  );
}

/// 화면 폭 기준(공통)
bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 900;
