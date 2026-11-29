// 수집 상태 패널: 마지막 수집 시각과 출처별 결과(status.json). 없으면 안내만 한다.
import 'package:flutter/material.dart';

import '../data/models.dart';
import 'event_list.dart' show Tag;
import 'labels.dart';

/// 마지막 수집 시각과 출처별 수집 결과(status.json). 없으면 안내만 하고 달력은 그대로 쓴다.
class StatusPanel extends StatelessWidget {
  final DataStatus? status;
  final bool loaded;
  const StatusPanel({super.key, required this.status, required this.loaded});

  static String _time(DateTime? t) => t == null
      ? '알 수 없음'
      : '${t.year}.${two(t.month)}.${two(t.day)} ${two(t.hour)}:${two(t.minute)}';

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const SizedBox.shrink();
    final s = status;
    if (s == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Text(
          '수집 상태 정보를 불러오지 못했어요. 달력 일정은 그대로 볼 수 있어요.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      );
    }
    final ok = s.collectionResult == 'SUCCESS';
    final resultText = switch (s.collectionResult) {
      'SUCCESS' => '정상',
      'PARTIAL' => '일부 출처 실패',
      'FAILED' => '수집 실패',
      _ => '상태 미상',
    };
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          leading: Icon(
            ok ? Icons.check_circle_outline : Icons.warning_amber_rounded,
            color: ok ? groupColor[EventGroup.announce] : AppColors.warn,
            size: 20,
          ),
          title: Text(
            '마지막 수집 ${_time(s.collectionFinishedAt)} · $resultText',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          subtitle: Text(
            s.calendarGenerated
                ? '달력 생성 ${_time(s.calendarGeneratedAt)} (한국 시각)'
                : '달력 생성 미완료',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          children: [
            for (final src in s.sources)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 56,
                      child: Text(
                        sourceName[src.source] ?? src.source,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Tag(
                      switch (src.result) {
                        'SUCCESS' => '성공',
                        'FAILED' => '실패',
                        'MISSING' => '기록 없음',
                        'SKIPPED' => '수집 제외',
                        _ => src.result,
                      },
                      fg: src.result == 'SUCCESS'
                          ? groupColor[EventGroup.announce]!
                          : AppColors.warn,
                      bg: src.result == 'SUCCESS'
                          ? const Color(0xFFE6F4F1)
                          : const Color(0xFFFFF3E0),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        src.announcements == null
                            ? ''
                            : '공고 ${src.announcements}건 · 일정 ${src.events ?? 0}건',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
