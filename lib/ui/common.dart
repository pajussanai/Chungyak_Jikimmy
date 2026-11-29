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

/// 공급유형 배지: 계열 색(옅은 배경 + 진한 글자) + 임대(열쇠)·분양(건물) 아이콘 + 유형 이름
class SupplyBadge extends StatelessWidget {
  final String? supplyType;
  const SupplyBadge(this.supplyType, {super.key});
  @override
  Widget build(BuildContext context) {
    final f = familyOf(supplyType);
    final c = categoryOf(supplyType);
    final color = f == null ? AppColors.muted : familyColor[f]!;
    final soft = f == null ? const Color(0xFFF3F4F6) : familySoft[f]!;
    final name = supplyType == null
        ? '유형 미상'
        : supplyTypeName[supplyType] ?? supplyType!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(categoryIcon[c], size: 13, color: color),
          const SizedBox(width: 3),
          Text(
            name,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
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

/// 상태 라벨: 주택 계열 색과 겹치지 않게 흑·백·회색 형태로 구분한다(색이 아니라 모양으로).
///   접수 중 = 검정 바탕 흰 글자 / 예정 = 흰 바탕 검정 테두리 / 진행 중 = 회색 바탕
///   일정 미정 = 흰 바탕 회색 테두리 / 종료·이력 = 옅은 회색 바탕 회색 글자
const stateStyle = {
  'APPLYING': (Colors.white, Color(0xFF111827), null),
  'UPCOMING': (Color(0xFF111827), Colors.white, Color(0xFF111827)),
  'OPEN': (Color(0xFF111827), Color(0xFFE5E7EB), null),
  'UNSCHEDULED': (Color(0xFF4B5563), Colors.white, Color(0xFF9CA3AF)),
  'CLOSED': (Color(0xFF4B5563), Color(0xFFF3F4F6), null),
  'ARCHIVED': (Color(0xFF4B5563), Color(0xFFF3F4F6), null),
};

Tag stateTag(String ds) => Tag(
  stateName[ds]!,
  fg: stateStyle[ds]!.$1,
  bg: stateStyle[ds]!.$2,
  border: stateStyle[ds]!.$3,
);

/// 정정·취소 = 빨강 바탕 흰 글자(가장 주의), 신규 = 노랑 바탕
const correctionTag = Tag('정정', fg: Colors.white, bg: Color(0xFFB91C1C));
const cancelTag = Tag('취소', fg: Colors.white, bg: Color(0xFFB91C1C));
const newTag = Tag('신규', fg: Color(0xFF111827), bg: Color(0xFFFDE047));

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

/// 칩 채움색: 선택하면 [c], 아니면 흰색(테마의 기본 선택색 대신 의미 색을 쓰고 싶을 때)
WidgetStateProperty<Color?> chipFill(Color c) =>
    WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.selected) ? c : Colors.white,
    );
