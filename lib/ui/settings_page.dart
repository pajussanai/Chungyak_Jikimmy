// 설정: 캘린더 표시 옵션(지난 일정·모집공고·계약·입주 예정·기타), 데이터 상태·출처 안내, 이 브라우저 저장 정보.
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import 'labels.dart';
import 'sources_page.dart';
import 'status_panel.dart';

class SettingsPage extends StatelessWidget {
  final AppState app;
  final DataStatus? status;
  final bool statusLoaded;
  const SettingsPage({
    super.key,
    required this.app,
    required this.status,
    required this.statusLoaded,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final f = app.calendarFilter;
      void setGroup(EventGroup g, bool on) => app.setCalendarFilter(
        f.copyWith(groups: on ? {...f.groups, g} : ({...f.groups}..remove(g))),
      );
      Widget groupSwitch(EventGroup g, String sub) => SwitchListTile(
        secondary: Icon(groupIcon[g], color: groupColor[g]),
        title: Text('${groupName[g]} 일정 표시'),
        subtitle: Text(sub),
        value: f.groups.contains(g),
        onChanged: (v) => setGroup(g, v),
      );
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            children: [
              const _Title(Icons.calendar_month_outlined, '캘린더 표시'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.history,
                        color: AppColors.navy,
                      ),
                      title: const Text('지난 일정 표시'),
                      subtitle: const Text('오늘 이전에 끝난 일정도 달력에 보여요.'),
                      value: f.showPast,
                      onChanged: (v) =>
                          app.setCalendarFilter(f.copyWith(showPast: v)),
                    ),
                    const Divider(height: 1),
                    groupSwitch(EventGroup.contract, '계약 시작·기간 일정(기본 꺼짐)'),
                    groupSwitch(EventGroup.moveIn, '월 단위 입주 예정(기본 꺼짐)'),
                    groupSwitch(EventGroup.notice, '모집공고 게시일(기본 꺼짐)'),
                    groupSwitch(EventGroup.other, '주택열람 등 기타 일정(기본 꺼짐)'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                child: Text(
                  app.activeFavorite == null
                      ? '지금 캘린더 조건에 바로 적용돼요. 다음 접속에도 쓰려면 캘린더에서 ☆로 저장하세요.'
                      : '적용 중인 "${app.activeFavorite!.name}"에서 바뀐 내용은 캘린더의 ☆에서 저장할 수 있어요.',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
              const SizedBox(height: 18),
              const _Title(Icons.cloud_done_outlined, '데이터'),
              StatusPanel(status: status, loaded: statusLoaded),
              const SizedBox(height: 6),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.info_outline,
                    color: AppColors.navy,
                  ),
                  title: const Text('데이터 출처 및 이용 안내'),
                  subtitle: const Text('청약홈 · LH · 마이홈 · SH 수집 방식과 이용 조건'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showSourcesPage(context, status),
                ),
              ),
              const SizedBox(height: 18),
              const _Title(Icons.lock_outline, '이 브라우저에 저장된 정보'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.star_outline_rounded,
                        color: Color(0xFFD9A400),
                      ),
                      title: Text(
                        '즐겨찾기 필터 ${app.favorites.length}개 · 관심 공고 ${app.bookmarks.length}건',
                      ),
                      subtitle: const Text(
                        '서버로 보내지 않고 이 브라우저에만 저장돼요. 다른 기기와는 공유되지 않아요.',
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.delete_outline,
                        color: AppColors.sunday,
                      ),
                      title: const Text('저장 정보 모두 지우기'),
                      onTap: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('저장 정보 지우기'),
                            content: const Text(
                              '이 브라우저에 저장한 즐겨찾기 필터와 관심 공고를 모두 지울까요?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('취소'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: const Text('지우기'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) await app.clearLocal();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '※ 참고용 정보입니다. 신청 전 반드시 원문 공고를 확인하세요. 청약지키미는 각 기관의 공식 서비스가 아니에요.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Title extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Title(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
    child: Row(
      children: [
        Icon(icon, size: 20, color: AppColors.navy),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
      ],
    ),
  );
}
