import 'package:flutter/material.dart';

import 'data/repository.dart';
import 'ui/home_page.dart';
import 'ui/labels.dart';

void main() {
  runApp(ChungyakJikimmyApp(repo: CalendarRepository(httpFetcher())));
}

class ChungyakJikimmyApp extends StatelessWidget {
  final CalendarRepository repo;
  final DateTime? today;
  const ChungyakJikimmyApp({super.key, required this.repo, this.today});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '청약지키미',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy,
        surface: AppColors.ivory,
      ),
      scaffoldBackgroundColor: AppColors.ivory,
    ),
    home: HomePage(repo: repo, today: today),
  );
}
