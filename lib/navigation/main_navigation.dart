import 'dart:async';

import 'package:flutter/material.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/planos_de_treino/planos_de_treino_screen.dart';
import '../screens/academia/academia_screen.dart';
import '../screens/perfil/perfil_screen.dart';
import '../screens/nutrition/nutrition_screen.dart';
import '../screens/rotina/weekly_routine_screen.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/app_data_service.dart';
import '../services/cloud_sync_service.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => MainNavigationState();
}

class MainNavigationState extends State<MainNavigation>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final Set<int> _visitedIndexes = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncAfterResume());
    }
  }

  Future<void> _syncAfterResume() async {
    final auth = AuthService();
    if (!auth.isAuthenticated) return;

    final onlineSession = await auth.refreshSession();
    if (!onlineSession || !auth.isAuthenticated) {
      if (mounted) setState(() {});
      return;
    }

    try {
      await CloudSyncService().syncNow();
      await AppDataService.reloadAll();
      if (mounted) setState(() {});
    } catch (_) {
      // Local data remains available; the next resume/manual sync retries.
    }
  }

  void setIndex(int index) {
    if (index < 0 || index >= _screens.length || index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
      _visitedIndexes.add(index);
    });
  }

  final List<Widget> _screens = [
    const DashboardScreen(),
    const WeeklyRoutineScreen(), // Weekly Routine/Calendar
    const PlanosDeTreinoScreen(), // Cardio: Quick Activity, Plans, Challenges
    const AcademiaScreen(), // Gym: Workout Sheets, Library, Sessions
    const NutritionScreen(), // Offline meal planner, recipes and shopping list
    const PerfilScreen(), // Profile: History, Stats, Personal Records
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: List.generate(_screens.length, (index) {
          final isActive = index == _currentIndex;
          return Offstage(
            offstage: !isActive,
            child: TickerMode(
              enabled: isActive,
              child: _visitedIndexes.contains(index)
                  ? _screens[index]
                  : const SizedBox.shrink(),
            ),
          );
        }),
      ),
      bottomNavigationBar: NavigationBar(
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        selectedIndex: _currentIndex,
        onDestinationSelected: setIndex,
        backgroundColor: AppColors.surfaceContainerHigh,
        indicatorColor: AppColors.primaryContainer,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Rotina',
          ),
          NavigationDestination(icon: Icon(Icons.speed), label: 'Cardio'),
          NavigationDestination(
            icon: Icon(Icons.fitness_center),
            label: 'Academia',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            label: 'Cardápio',
          ),
          NavigationDestination(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
