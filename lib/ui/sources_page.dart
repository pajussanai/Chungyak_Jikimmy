// 데이터 출처 및 이용 안내: 출처별 기관·서비스·원문 사이트·이용 조건 확인 결과, 데이터 기준 시각, 비제휴 안내.
// 이용 조건은 공식 페이지에서 확인한 내용만 '확인'으로 적고, 확인하지 못한 항목은 '미확인'으로 둔다.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models.dart';
import 'event_list.dart' show Tag;
import 'labels.dart';

enum TermsCheck { confirmed, partial, unconfirmed }

class SourceInfo {
  final String? code; // 데이터의 출처 코드(APPLYHOME 등), 기타는 null
  final String organization, service, summary, howCollected;
  final String? siteUrl;
  final TermsCheck check;
  final List<(String, String)> terms; // (항목, 확인 결과)
  final String? termsUrl;
  const SourceInfo({
    this.code,
    required this.organization,
    required this.service,
    required this.summary,
    this.siteUrl,
    required this.howCollected,
    required this.check,
    required this.terms,
    this.termsUrl,
  });
}

/// 출처 목록(확인일 2026-11-28). 근거 페이지는 termsUrl.
const termsCheckedOn = '2026-11-28';
const sources = <SourceInfo>[
  SourceInfo(
    code: 'APPLYHOME',
    organization: '한국부동산원',
    service: '청약홈',
    summary: '이용허락범위 제한 없음 확인 / 운영단계 심의승인 필요',
    siteUrl: 'https://www.applyhome.co.kr',
    howCollected: '공공데이터포털 오픈API「한국부동산원_청약홈 분양정보 조회 서비스」',
    check: TermsCheck.partial,
    termsUrl: 'https://www.data.go.kr/data/15098547/openapi.do',
    terms: [
      ('데이터 이용허락범위', '공공데이터포털 표기 "이용허락범위 제한 없음", 무료 (확인)'),
      ('출처 표시 의무', '데이터셋 페이지에 별도 의무 문구 없음 (확인). 이 서비스는 출처를 표시함'),
      ('재배포·변경 조건', '데이터셋 페이지에 제한 문구 없음 (확인)'),
      ('API 승인 조건', '개발단계 자동승인, 운영단계 심의승인 (확인)'),
      ('운영 API 승인 상태', '승인 확인 안 됨(운영단계 심의승인 필요). 승인 전에는 자동 운영 수집을 하지 않음'),
      ('청약홈 사이트 저작권 정책', '미확인'),
    ],
  ),
  SourceInfo(
    code: 'LH',
    organization: '한국토지주택공사(LH)',
    service: 'LH 청약플러스',
    summary: '이용허락범위 제한 없음 확인',
    siteUrl: 'https://apply.lh.or.kr',
    howCollected:
        '공공데이터포털 오픈API「한국토지주택공사_분양임대공고문 조회 서비스」·「분양임대공고별 상세정보 조회 서비스」',
    check: TermsCheck.partial,
    termsUrl: 'https://www.data.go.kr/data/15058530/openapi.do',
    terms: [
      ('데이터 이용허락범위', '두 데이터셋 모두 "이용허락범위 제한 없음", 무료 (확인)'),
      ('출처 표시 의무', '데이터셋 페이지에 별도 의무 문구 없음 (확인). 이 서비스는 출처를 표시함'),
      ('재배포·변경 조건', '데이터셋 페이지에 제한 문구 없음 (확인)'),
      ('API 승인 조건', '개발단계·운영단계 모두 자동승인 (확인)'),
      ('LH 청약플러스 사이트 저작권 정책', '미확인(사이트에 저작권 정책 링크 없음)'),
    ],
  ),
  SourceInfo(
    code: 'MYHOME',
    organization: '국토교통부',
    service: '마이홈포털',
    summary: '이용허락범위 제한 없음 확인 / 하루 1,000건 호출 제한 관리',
    siteUrl: 'https://www.myhome.go.kr',
    howCollected: '공공데이터포털 오픈API「국토교통부_마이홈포털 공공주택 모집공고 조회 서비스」',
    check: TermsCheck.partial,
    termsUrl: 'https://www.data.go.kr/data/15108420/openapi.do',
    terms: [
      ('데이터 이용허락범위', '"이용허락범위 제한 없음", 무료 (확인)'),
      ('출처 표시 의무', '데이터셋 페이지에 별도 의무 문구 없음 (확인). 이 서비스는 출처를 표시함'),
      ('재배포·변경 조건', 'API 데이터: 데이터셋 페이지에 제한 문구 없음 (확인)'),
      ('API 승인 조건', '개발단계·운영단계 모두 자동승인 (확인)'),
      (
        '호출 관리',
        '개발계정 하루 1,000건 제한. 정기 수집은 하루 1회(1회 수집에 수 건 호출)로 제한 안에서 관리하고, '
            '개발·검증용 호출은 정기 수집과 구분함. 방문자가 앱을 열 때는 정적 파일만 읽고 외부 API를 호출하지 않음',
      ),
      (
        '마이홈포털 사이트 약관',
        '회원이 사이트에서 얻은 정보의 사전승낙 없는 복제·제공을 금지 (확인). 이 서비스는 사이트가 아닌 공공데이터포털 API 데이터를 사용',
      ),
    ],
  ),
  SourceInfo(
    code: 'SH_PORTAL',
    organization: '서울특별시 · 서울주택도시개발공사(SH)',
    service: '서울주거포털',
    summary: '재게시 이용 조건 미확인 / 서울시 사전 협의 필요',
    siteUrl: 'https://housing.seoul.go.kr',
    howCollected: '서울주거포털 공개 웹페이지(공고 목록·상세)에서 수집한 데이터(오픈API 아님)',
    check: TermsCheck.unconfirmed,
    termsUrl: 'https://www.seoul.go.kr/helper/copyright.do',
    terms: [
      ('재게시 이용 조건', '미확인: 해당 페이지에 공공누리 표시 없음'),
      ('서울시 사전 협의', '필요(서울시 저작권 정책: 공공누리가 없는 자료는 사전 협의 후 이용). 협의하지 않은 상태'),
      ('공식 허가·제휴', '받지 않음'),
      ('출처 표시 의무', '미확인(공공누리 제1~4유형이면 출처 표시 의무). 이 서비스는 출처를 표시함'),
      ('API 승인 조건', '해당 없음(오픈API 아님)'),
      ('자동 수집', 'robots.txt 전체 허용 (확인). 별도 이용약관 없음'),
    ],
  ),
  SourceInfo(
    organization: '경상북도개발공사 · 강원개발공사 · 광주광역시도시공사 등',
    service: '지방 공사 등 기타',
    summary: '수집하지 않음(원문 링크만)',
    howCollected: '수집하지 않음. 일부 공고의 원문 링크가 각 공사 홈페이지로 연결됨',
    check: TermsCheck.unconfirmed,
    terms: [('이용허락범위', '해당 없음(데이터 미수집, 원문 링크만 제공)'), ('각 기관 저작권 정책', '미확인')],
  ),
];

Future<void> showSourcesPage(BuildContext context, DataStatus? status) =>
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => SourcesPage(status: status)));

class SourcesPage extends StatelessWidget {
  final DataStatus? status;
  const SourcesPage({super.key, this.status});

  static String _time(DateTime? t) => t == null
      ? '확인할 수 없음'
      : '${t.year}.${two(t.month)}.${two(t.day)} ${two(t.hour)}:${two(t.minute)} (한국 시각)';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('데이터 출처 및 이용 안내'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Box(
                children: [
                  const _H('안내'),
                  const Text(
                    '청약지키미는 공공기관이 공개한 청약·공공주택 모집 공고의 일정을 모아 달력으로 보여 주는 '
                    '개인 비영리 서비스입니다. 한국부동산원, 한국토지주택공사(LH), 국토교통부, '
                    '서울주택도시개발공사(SH) 등 어떤 공공기관과도 공식 제휴·보증 관계가 없습니다.',
                    style: TextStyle(height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '수집·가공 과정에서 누락이나 오류가 있을 수 있습니다. 신청 전 반드시 각 기관의 원문 공고를 확인하세요.',
                    style: TextStyle(height: 1.5, color: AppColors.warn),
                  ),
                  const SizedBox(height: 12),
                  _Row('데이터 기준(마지막 수집)', _time(status?.collectionFinishedAt)),
                  _Row('달력 생성', _time(status?.calendarGeneratedAt)),
                  const _Row('이용 조건 확인일', termsCheckedOn),
                ],
              ),
              const SizedBox(height: 12),
              for (final s in sources) ...[
                _SourceCard(s, status),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  final SourceInfo s;
  final DataStatus? status;
  const _SourceCard(this.s, this.status);

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (s.check) {
      TermsCheck.confirmed => (
        '이용 조건 확인',
        const Color(0xFF0F766E),
        const Color(0xFFE6F4F1),
      ),
      TermsCheck.partial => ('일부 확인', AppColors.warn, const Color(0xFFFFF3E0)),
      TermsCheck.unconfirmed => (
        '미확인',
        AppColors.sunday,
        const Color(0xFFFDECEA),
      ),
    };
    final st = s.code == null
        ? null
        : status?.sources.where((x) => x.source == s.code).firstOrNull;
    final pub = s.code == null ? null : status?.published[s.code];
    return _Box(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              s.service,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            Tag(label, fg: fg, bg: bg),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          s.summary,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
        const SizedBox(height: 6),
        _Row('기관', s.organization),
        _Row('수집 방식', s.howCollected),
        if (st != null)
          _Row(
            '최근 수집',
            '${switch (st.result) {
              'SUCCESS' => '성공',
              'SKIPPED' => st.skipReason == 'OPERATION_NOT_APPROVED' ? '정기 수집 제외(운영 승인 전, 기존 공고 유지)' : st.skipReason == 'DAILY_BUDGET' ? '수집 건너뜀(하루 호출 한도 관리)' : '수집 제외',
              _ => '실패',
            }}'
                '${st.announcements == null ? '' : ' · 공고 ${st.announcements}건 · 일정 ${st.events ?? 0}건'}',
          ),
        if (pub != null) _Row('달력 공개 데이터', '공고 ${pub.$1}건 · 일정 ${pub.$2}건'),
        for (final (k, v) in s.terms) _Row(k, v),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            if (s.siteUrl != null) _Link('원문 사이트', s.siteUrl!),
            if (s.termsUrl != null) _Link('이용 조건 근거', s.termsUrl!),
          ],
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  final List<Widget> children;
  const _Box({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.navy,
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  final String label, value;
  const _Row(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, color: AppColors.text),
          ),
        ),
      ],
    ),
  );
}

class _Link extends StatelessWidget {
  final String label, url;
  const _Link(this.label, this.url);
  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.navy,
      padding: EdgeInsets.zero,
    ),
    onPressed: () => launchUrl(Uri.parse(url), webOnlyWindowName: '_blank'),
    icon: const Icon(Icons.open_in_new, size: 16),
    label: Text(label),
  );
}
