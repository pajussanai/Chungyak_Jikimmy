// 청약 조건: 공급유형을 고르면 가장 일반적인 최근 청약 조건을 아주 간략히 보여 준다.
// 넓은 화면은 왼쪽 유형 목록 + 오른쪽 조건, 모바일은 위 유형 칩 + 아래 조건.
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/housing_guide.dart';
import 'common.dart';
import 'labels.dart';

class GuidePage extends StatefulWidget {
  final AppState app;
  const GuidePage({super.key, required this.app});
  @override
  State<GuidePage> createState() => _GuidePageState();
}

class _GuidePageState extends State<GuidePage> {
  String selected = 'HAPPY';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app,
    builder: (context, _) {
      final counts = <String, int>{};
      for (final e in widget.app.entries.values) {
        if (e.state == 'ARCHIVED' || e.supplyType == null) continue;
        counts[e.supplyType!] = (counts[e.supplyType!] ?? 0) + 1;
      }
      final picker = _TypePicker(
        selected: selected,
        counts: counts,
        onSelect: (t) => setState(() => selected = t),
      );
      final detail = _GuideCard(type: selected, count: counts[selected] ?? 0);
      if (isWide(context)) {
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 380,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 8, 24),
                    children: [const _Intro(), picker],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 16, 24),
                    children: [detail],
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [const _Intro(), picker, const SizedBox(height: 12), detail],
      );
    },
  );
}

class _Intro extends StatelessWidget {
  const _Intro();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(4, 4, 4, 12),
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
          '가장 일반적인 최근 기준을 아주 간략히 정리했어요. 같은 유형도 공고마다 소득·자산 기준과 순위가 다르니 신청 전 원문 공고를 꼭 확인하세요.',
          style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.45),
        ),
      ],
    ),
  );
}

/// 계열별 유형 선택(데이터에 공고가 있는 유형은 건수 표시)
class _TypePicker extends StatelessWidget {
  final String selected;
  final Map<String, int> counts;
  final ValueChanged<String> onSelect;
  const _TypePicker({
    required this.selected,
    required this.counts,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final fam in HousingFamily.values) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: familyColor[fam],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                familyName[fam]!,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: familyColor[fam],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                categoryName[categoryOfFamily(fam)]!,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final t in familyTypes[fam]!.where(typeGuide.containsKey))
              ChoiceChip(
                label: Text(
                  counts[t] == null
                      ? supplyTypeName[t] ?? t
                      : '${supplyTypeName[t] ?? t} ${counts[t]}',
                ),
                selected: selected == t,
                showCheckmark: false,
                color: chipFill(familyColor[fam]!),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: selected == t ? FontWeight.w800 : FontWeight.w500,
                  color: selected == t ? Colors.white : AppColors.text,
                ),
                side: BorderSide(
                  color: selected == t
                      ? familyColor[fam]!
                      : const Color(0xFFD1D5DB),
                ),
                onSelected: (_) => onSelect(t),
              ),
          ],
        ),
      ],
    ],
  );
}

class _GuideCard extends StatelessWidget {
  final String type;
  final int count;
  const _GuideCard({required this.type, required this.count});
  @override
  Widget build(BuildContext context) {
    final g = typeGuide[type]!;
    final fam = familyOf(type);
    final color = fam == null ? AppColors.text : familyColor[fam]!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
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
            const SizedBox(height: 8),
            Text(
              supplyTypeName[type] ?? type,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              g.summary,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
            if (fam != null) ...[
              const SizedBox(height: 2),
              Text(
                familyIntro[fam]!,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1),
            for (final it in g.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 92,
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
            const Divider(height: 1),
            const SizedBox(height: 10),
            Text(
              count > 0 ? '지금 청약지키미에 있는 공고 $count건' : '지금 청약지키미에 이 유형 공고가 없어요',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '※ 소득 %는 전년도 도시근로자 가구원수별 월평균소득 기준이에요. 자산·자동차 기준과 세부 순위는 공고마다 확인하세요.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
