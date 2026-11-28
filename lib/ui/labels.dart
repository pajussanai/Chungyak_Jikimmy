// 표시용 이름·색. 종류 코드는 index.json legend와 같다.
import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF1B2A4A);
  static const navySoft = Color(0xFFE8ECF3);
  static const ivory = Color(0xFFFBF9F4);
  static const line = Color(0xFFE3DED3);
  static const text = Color(0xFF1F2328);
  static const muted = Color(0xFF6B6F76);
  static const sunday = Color(0xFFC0392B);
  static const saturday = Color(0xFF2E5AAC);
  static const warn = Color(0xFFB45309);
}

/// 일정 종류 코드 → 화면 이름
const typeName = {
  'N': '모집공고',
  'A': '청약 접수',
  'S': '특별공급 접수',
  'R1': '1순위 접수',
  'R2': '2순위 접수',
  'R3': '3·4순위 접수',
  'G': '일반공급 접수',
  'DT': '서류제출 대상자 발표',
  'D': '서류 제출',
  'W': '당첨자 발표',
  'C': '계약',
  'CS': '계약 시작',
  'MI': '입주 예정',
  'O': '기타',
};

/// 상세 파일의 종류(전체 이름) → 화면 이름
const detailTypeName = {
  'NOTICE': '모집공고',
  'APPLY': '청약 접수',
  'SPECIAL': '특별공급 접수',
  'RANK1': '1순위 접수',
  'RANK2': '2순위 접수',
  'RANK3': '3·4순위 접수',
  'GENERAL': '일반공급 접수',
  'DOC_TARGET_ANNOUNCE': '서류제출 대상자 발표',
  'DOCS': '서류 제출',
  'WINNER': '당첨자 발표',
  'CONTRACT': '계약',
  'MOVE_IN': '입주 예정',
  'OTHER': '기타',
};

/// 일정 묶음(색 구분): 접수·발표·서류·계약·공고·입주
enum EventGroup { apply, announce, docs, contract, notice, moveIn, other }

EventGroup groupOf(String code) => switch (code) {
  'A' || 'S' || 'R1' || 'R2' || 'R3' || 'G' => EventGroup.apply,
  'W' || 'DT' => EventGroup.announce,
  'D' => EventGroup.docs,
  'C' || 'CS' => EventGroup.contract,
  'N' => EventGroup.notice,
  'MI' => EventGroup.moveIn,
  _ => EventGroup.other,
};

const groupColor = {
  EventGroup.apply: Color(0xFF1B2A4A), // 네이비: 접수
  EventGroup.announce: Color(0xFF0F766E), // 청록: 발표
  EventGroup.docs: Color(0xFFB45309), // 호박: 서류
  EventGroup.contract: Color(0xFF6D28D9), // 보라: 계약
  EventGroup.notice: Color(0xFF6B7280), // 회색: 공고
  EventGroup.moveIn: Color(0xFF8B5E34), // 갈색: 입주
  EventGroup.other: Color(0xFF9CA3AF),
};

const groupName = {
  EventGroup.apply: '접수',
  EventGroup.announce: '발표',
  EventGroup.docs: '서류',
  EventGroup.contract: '계약',
  EventGroup.notice: '공고',
  EventGroup.moveIn: '입주',
};

const sourceName = {
  'APPLYHOME': '청약홈',
  'LH': 'LH',
  'MYHOME': '마이홈',
  'SH_PORTAL': 'SH',
};

const supplyTypeName = {
  'PRIVATE_SALE': '민영 분양',
  'PUBLIC_SALE': '공공 분양',
  'NEWLYWED_HOPE': '신혼희망타운',
  'PRE_SALE': '사전청약',
  'URBAN_HOUSING': '도시형생활주택',
  'OFFICETEL': '오피스텔',
  'PRIVATE_RENT': '민간임대',
  'LODGING': '생활숙박시설',
  'RANDOM': '무순위',
  'RESUPPLY': '재공급',
  'PUBLIC_SUPPORT_PRIVATE_RENT': '공공지원민간임대',
  'ARBITRARY_SUPPLY': '임의공급',
  'PUBLIC_RENT': '공공임대',
  'NATIONAL_RENT': '국민임대',
  'PERMANENT_RENT': '영구임대',
  'HAPPY': '행복주택',
  'LONG_JEONSE': '장기전세',
  'PURCHASE_RENT': '매입임대',
  'JEONSE_RENT': '전세임대',
  'INTEGRATED_PUBLIC_RENT': '통합공공임대',
  'OTHER': '기타',
};

const statusName = {
  'ACTIVE': '진행',
  'CLOSED': '마감',
  'CORRECTION': '정정',
  'CANCEL_SUSPECTED': '취소 확인 필요',
  'CANCELLED': '취소',
  'UNKNOWN': '상태 미상',
};

String two(int n) => n.toString().padLeft(2, '0');
String ymdOf(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
String ymOf(DateTime d) => '${d.year}-${two(d.month)}';
const weekdayKo = ['월', '화', '수', '목', '금', '토', '일'];

/// '2026-12-01' → '12.1(화)'
String shortDate(String ymd) {
  final d = DateTime.parse(ymd);
  return '${d.month}.${d.day}(${weekdayKo[d.weekday - 1]})';
}
