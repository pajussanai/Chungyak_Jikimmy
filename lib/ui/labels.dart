// 표시용 이름·색. 종류 코드는 index.json legend와 같다.
import 'package:flutter/material.dart';

import '../data/filters.dart';

export '../data/filters.dart'
    show EventGroup, groupOf, HousingCategory, categoryOf;

class AppColors {
  // 디자인 토큰: 딥 네이비(주색) · 부드러운 블루(보조) · 따뜻한 아이보리(배경) · 화이트(면)
  static const navy = Color(0xFF1E3A5F); // Primary
  static const navySoft = Color(0xFFE3ECF7); // Secondary(부드러운 블루)
  static const ivory = Color(0xFFFAF8F4); // Background
  static const surface = Colors.white;
  static const line = Color(0xFFE6E1D8); // Border(연한 웜그레이)
  static const text = Color(0xFF22262B); // Text Primary(차콜)
  static const muted = Color(0xFF6B7078); // Text Secondary
  static const success = Color(0xFF2F7D5B);
  static const sunday = Color(0xFFC0392B);
  static const saturday = Color(0xFF2F5FA8);
  static const warn = Color(0xFFB45309);
  // 주택 대분류
  static const rental = Color(0xFF2F6FB2); // 임대: 블루
  static const rentalSoft = Color(0xFFE5EEF8);
  static const sale = Color(0xFF2E7D5B); // 분양: 그린
  static const saleSoft = Color(0xFFE3F1EA);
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

const groupColor = {
  EventGroup.apply: Color(0xFF2F6FB2), // 블루: 청약 접수
  EventGroup.announce: Color(0xFF6D4AAE), // 퍼플: 당첨자 발표
  EventGroup.docs: Color(0xFFC2620E), // 오렌지: 서류
  EventGroup.contract: Color(0xFF3D4550), // 진한 중립색: 계약
  EventGroup.notice: Color(0xFF8A8F98), // 회색: 모집공고
  EventGroup.moveIn: Color(0xFF8B5E34), // 갈색: 입주 예정
  EventGroup.other: Color(0xFF9CA3AF),
};

const groupIcon = {
  EventGroup.apply: Icons.assignment_outlined,
  EventGroup.announce: Icons.campaign_outlined,
  EventGroup.docs: Icons.folder_open_outlined,
  EventGroup.contract: Icons.draw_outlined,
  EventGroup.notice: Icons.article_outlined,
  EventGroup.moveIn: Icons.home_outlined,
  EventGroup.other: Icons.more_horiz,
};

/// 주택 대분류 이름·색·아이콘(색만으로 구분하지 않도록 아이콘·글자를 함께 쓴다)
const categoryName = {
  HousingCategory.rental: '임대주택',
  HousingCategory.sale: '분양주택',
  HousingCategory.other: '기타',
};
const categoryColor = {
  HousingCategory.rental: AppColors.rental,
  HousingCategory.sale: AppColors.sale,
  HousingCategory.other: AppColors.muted,
};
const categorySoft = {
  HousingCategory.rental: AppColors.rentalSoft,
  HousingCategory.sale: AppColors.saleSoft,
  HousingCategory.other: Color(0xFFF1F1F1),
};
const categoryIcon = {
  HousingCategory.rental: Icons.key_outlined,
  HousingCategory.sale: Icons.apartment_outlined,
  HousingCategory.other: Icons.home_work_outlined,
};

const statusOptionName = {
  'APPLY_UPCOMING': '접수 예정',
  'APPLYING': '접수 중',
  'APPLY_CLOSED': '접수 종료',
  'IN_PROGRESS': '모집 진행 중',
  'FINISHED': '모집 종료',
  'UNSCHEDULED': '일정 미정',
  'CORRECTION': '정정공고',
};

/// 필터·범례 이름(표시 순서)
const groupName = {
  EventGroup.apply: '청약 접수',
  EventGroup.announce: '당첨자 발표',
  EventGroup.docs: '서류 제출',
  EventGroup.contract: '계약',
  EventGroup.notice: '모집공고',
  EventGroup.other: '기타',
  EventGroup.moveIn: '입주 예정',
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
