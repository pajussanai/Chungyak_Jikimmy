// 청약 조건: 계열별 공급유형 목록. 유형을 누르면 가장 일반적인 최근 청약 조건과 용어 풀이를 팝업으로 보여 준다.
// 팝업은 넓은 화면에서 대화상자, 모바일에서 바텀시트.
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/housing_guide.dart';
import 'common.dart';
import 'labels.dart';

class GuidePage extends StatelessWidget {
  final AppState app;
  const GuidePage({super.key, required this.app});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final counts = <String, int>{};
      for (final e in app.entries.values) {
        if (e.state == 'ARCHIVED' || e.supplyType == null) continue;
        counts[e.supplyType!] = (counts[e.supplyType!] ?? 0) + 1;
      }
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const _Intro(),
              for (final fam in HousingFamily.values)
                _FamilySection(
                  family: fam,
                  counts: counts,
                  onOpen: (t) => showTypeGuide(context, t, counts[t] ?? 0),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _Intro extends StatelessWidget {
  const _Intro();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(2, 4, 2, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '유형별 청약 조건',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        SizedBox(height: 4),
        Text(
          '유형을 누르면 가장 일반적인 최근 조건을 간략히 보여 드려요. 같은 유형도 공고마다 소득·자산 기준과 순위가 다르니 신청 전 원문 공고를 꼭 확인하세요.',
          style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.45),
        ),
      ],
    ),
  );
}

/// 계열 한 묶음: 계열 이름·한 줄 설명 아래에 유형을 세로 목록(트리)으로. 누르면 조건 팝업.
class _FamilySection extends StatelessWidget {
  final HousingFamily family;
  final Map<String, int> counts;
  final ValueChanged<String> onOpen;
  const _FamilySection({
    required this.family,
    required this.counts,
    required this.onOpen,
  });
  @override
  Widget build(BuildContext context) {
    final color = familyColor[family]!;
    final types = familyTypes[family]!.where(typeGuide.containsKey).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                familyName[family]!,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                categoryIcon[categoryOfFamily(family)],
                size: 14,
                color: AppColors.muted,
              ),
              const SizedBox(width: 2),
              Text(
                categoryName[categoryOfFamily(family)]!,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 2, 0, 6),
            child: Text(
              familyIntro[family]!,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(left: 18),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                for (final (i, t) in types.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  InkWell(
                    onTap: () => onOpen(t),
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              supplyTypeName[t] ?? t,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          Text(
                            counts[t] == null ? '공고 없음' : '공고 ${counts[t]}건',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.text,
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 유형 조건 팝업
Future<void> showTypeGuide(BuildContext context, String type, int count) {
  final body = _GuideBody(type: type, count: count);
  if (isWide(context)) {
    return showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620, maxHeight: 760),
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
    builder: (_) => FractionallySizedBox(heightFactor: 0.88, child: body),
  );
}

class _GuideBody extends StatelessWidget {
  final String type;
  final int count;
  const _GuideBody({required this.type, required this.count});
  @override
  Widget build(BuildContext context) {
    final g = typeGuide[type]!;
    final fam = familyOf(type);
    final color = fam == null ? AppColors.text : familyColor[fam]!;
    final terms = termsFor(g);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      children: [
                        SupplyBadge(type),
                        if (fam != null)
                          Text(
                            familyName[fam]!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      supplyTypeName[type] ?? type,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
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
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            children: [
              Text(
                g.summary,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              if (fam != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    familyIntro[fam]!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              for (final it in g.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(
                          it.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          it.text,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.text,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (terms.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            size: 16,
                            color: AppColors.text,
                          ),
                          SizedBox(width: 4),
                          Text(
                            '용어 풀이',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final (term, desc) in terms)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '$term  ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text,
                                  ),
                                ),
                                TextSpan(text: desc),
                              ],
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF374151),
                              height: 1.45,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                count > 0
                    ? '지금 청약지키미에 있는 공고 $count건'
                    : '지금 청약지키미에 이 유형 공고가 없어요',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '※ 가장 일반적인 최근 기준을 요약했어요. 자산·자동차 기준과 세부 순위는 공고마다 다르니 신청 전 원문 공고를 확인하세요.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
