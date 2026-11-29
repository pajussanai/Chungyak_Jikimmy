// 표시용 이름·색. 종류 코드는 index.json legend와 같다.
import 'package:flutter/material.dart';

import '../data/filters.dart';

export '../data/filters.dart'
    show
        EventGroup,
        groupOf,
        HousingCategory,
        categoryOf,
        HousingFamily,
        familyOf,
        familyTypes,
        categoryOfFamily;

class AppColors {
  // 디자인 토큰: 흰 배경 · 진한 차콜 글자 · 선명한 블루(주요 동작·선택). 대비는 흰 바탕 기준 WCAG AA(4.5:1) 이상.
  static const navy = Color(
    0xFF1D4ED8,
  ); // Primary 블루(흰 바탕 대비 6.7:1, 흰 글자도 6.7:1)
  static const navySoft = Color(
    0xFFEAF0FD,
  ); // 선택 배경(옅은 블루, 글자는 Primary 이상으로 진하게)
  static const ivory = Colors.white; // 기본 배경(순백)
  static const surface = Colors.white;
  static const line = Color(0xFFE5E7EB); // 구분선(밝은 중립 회색)
  static const text = Color(0xFF111827); // 기본 글자(진한 차콜)
  static const muted = Color(0xFF4B5563); // 보조 글자(중간 회색, 7.6:1)
  static const success = Color(0xFF15803D);
  static const sunday = Color(0xFFB91C1C);
  static const saturday = Color(0xFF1D4ED8);
  static const warn = Color(0xFFB45309);
  // 주택 대분류
  static const rental = Color(0xFF1D4ED8); // 임대: 블루
  static const rentalSoft = Color(0xFFEFF4FF);
  static const sale = Color(0xFF15803D); // 분양: 그린(5.0:1)
  static const saleSoft = Color(0xFFECF8F0);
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

/// 일정 종류 라벨 색: 주택 계열 색과 겹치지 않도록 모두 진한 중립색으로 통일하고, 아이콘과 글자로 구분한다.
const groupColor = {
  EventGroup.apply: Color(0xFF1F2937),
  EventGroup.announce: Color(0xFF1F2937),
  EventGroup.docs: Color(0xFF1F2937),
  EventGroup.contract: Color(0xFF1F2937),
  EventGroup.notice: Color(0xFF4B5563),
  EventGroup.moveIn: Color(0xFF4B5563),
  EventGroup.other: Color(0xFF4B5563),
};

/// 주택 계열 이름·색(흰 바탕 대비 4.5:1 이상)·옅은 배경
const familyName = {
  HousingFamily.publicRent: '영구·국민임대',
  HousingFamily.happy: '행복주택',
  HousingFamily.purchaseJeonse: '매입·전세',
  HousingFamily.conversionPrivate: '분양전환·민간',
  HousingFamily.publicSale: '공공분양',
  HousingFamily.privateSale: '민영분양',
  HousingFamily.remainder: '잔여세대',
};
const familyColor = {
  HousingFamily.publicRent: Color(0xFF1D4ED8), // 블루
  HousingFamily.happy: Color(0xFF0F766E), // 청록
  HousingFamily.purchaseJeonse: Color(0xFF6D28D9), // 보라
  HousingFamily.conversionPrivate: Color(0xFF475569), // 슬레이트
  HousingFamily.publicSale: Color(0xFF15803D), // 그린
  HousingFamily.privateSale: Color(0xFFB45309), // 앰버
  HousingFamily.remainder: Color(0xFFBE123C), // 로즈
};
const familySoft = {
  HousingFamily.publicRent: Color(0xFFEFF4FF),
  HousingFamily.happy: Color(0xFFE6F5F3),
  HousingFamily.purchaseJeonse: Color(0xFFF3EEFF),
  HousingFamily.conversionPrivate: Color(0xFFF1F5F9),
  HousingFamily.publicSale: Color(0xFFECF8F0),
  HousingFamily.privateSale: Color(0xFFFEF3E2),
  HousingFamily.remainder: Color(0xFFFFF0F3),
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
