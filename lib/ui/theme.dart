// 공통 디자인 시스템: 흰 배경 · 진한 글자 · 얇은 테두리 · 작은 모서리 · 그림자 없음.
// 선택 상태는 선명한 블루(배경) + 흰 글자로 한눈에 구분한다. 터치 영역은 44px 이상.
import 'package:flutter/material.dart';

import 'labels.dart';

/// 공통 모서리(과하게 둥글지 않게)
const kRadius = 8.0;

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.navy,
    primary: AppColors.navy,
    onPrimary: Colors.white,
    secondaryContainer: AppColors.navySoft,
    onSecondaryContainer: AppColors.navy,
    surface: Colors.white,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
  );
  const radius = BorderRadius.all(Radius.circular(kRadius));
  bool sel(Set<WidgetState> s) => s.contains(WidgetState.selected);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    canvasColor: Colors.white,
    dividerColor: AppColors.line,
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
    textTheme: Typography.blackMountainView.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: AppColors.line),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      textStyle: TextStyle(fontSize: 14, color: AppColors.text),
    ),
    // 필터 칩: 선택 = 블루 배경 + 흰 굵은 글자, 미선택 = 흰 배경 + 진한 글자 + 회색 테두리
    chipTheme: ChipThemeData(
      color: WidgetStateProperty.resolveWith(
        (s) => sel(s) ? AppColors.navy : Colors.white,
      ),
      side: WidgetStateBorderSide.resolveWith(
        (s) => BorderSide(
          color: sel(s) ? AppColors.navy : const Color(0xFFD1D5DB),
        ),
      ),
      labelStyle: WidgetStateTextStyle.resolveWith(
        (s) => TextStyle(
          fontSize: 13,
          fontWeight: sel(s) ? FontWeight.w700 : FontWeight.w500,
          color: sel(s) ? Colors.white : AppColors.text,
        ),
      ),
      iconTheme: const IconThemeData(size: 16),
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 44),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size(48, 44),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        side: const BorderSide(color: Color(0xFFD1D5DB)),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.navy,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: AppColors.text),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      hintStyle: TextStyle(color: AppColors.muted),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Color(0xFFD1D5DB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Color(0xFFD1D5DB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.navy, width: 2),
      ),
    ),
    // 내비게이션: 선택 = 블루 아이콘·굵은 블루 글자 + 옅은 블루 표시, 미선택도 진한 회색(흐리지 않게)
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.navySoft,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 64,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: sel(s) ? AppColors.navy : const Color(0xFF374151),
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: sel(s) ? FontWeight.w800 : FontWeight.w500,
          color: sel(s) ? AppColors.navy : const Color(0xFF374151),
        ),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.navySoft,
      selectedIconTheme: IconThemeData(color: AppColors.navy),
      unselectedIconTheme: IconThemeData(color: Color(0xFF374151)),
      selectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: AppColors.navy,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: Color(0xFF374151),
      ),
    ),
    // 체크박스: 선택(전부·일부) = 블루 채움 + 흰 체크, 미선택 = 흰 바탕 회색 테두리
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => sel(s) ? AppColors.navy : Colors.white,
      ),
      checkColor: const WidgetStatePropertyAll(Colors.white),
      side: WidgetStateBorderSide.resolveWith(
        (s) => BorderSide(
          color: sel(s) ? AppColors.navy : const Color(0xFF9CA3AF),
          width: 1.6,
        ),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => sel(s) ? Colors.white : const Color(0xFF6B7280),
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => sel(s) ? AppColors.navy : const Color(0xFFE5E7EB),
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => sel(s) ? AppColors.navy : const Color(0xFFD1D5DB),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      textColor: AppColors.text,
      iconColor: AppColors.text,
    ),
  );
}
