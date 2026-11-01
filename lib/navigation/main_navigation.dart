import 'package:flutter/material.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/planos_de_treino/planos_de_treino_screen.dart';
import '../screens/academia/academia_screen.dart';
import '../screens/nutrition/nutrition_screen.dart';
import '../screens/rotina/weekly_routine_screen.dart';
import '../theme/app_theme.dart';
import '../services/local_storage_service.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => MainNavigationState();
}

class MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  final Set<int> _visitedIndexes = {0};
  final Map<int, int> _tabRevisions = {0: LocalStorageService().revision};
  late final GlobalKey<WeeklyRoutineScreenState> _routineKey;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _routineKey = GlobalKey();
    _screens = [
      const DashboardScreen(),
      WeeklyRoutineScreen(key: _routineKey), // Weekly Routine/Calendar
      const PlanosDeTreinoScreen(), // Cardio: Quick Activity, Plans, Challenges
      const AcademiaScreen(), // Gym: Workout Sheets, Library, Sessions
      const NutritionScreen(), // Offline meal planner, recipes and shopping list
    ];
  }

  void setIndex(int index) {
    if (index < 0 || index >= _screens.length || index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
      _visitedIndexes.add(index);
      _tabRevisions[index] = LocalStorageService().revision;
    });
    if (index == 1) {
      // The Rotina tab should land on today's card every time it is opened,
      // without an animated scroll.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _routineKey.currentState?.focusToday();
      });
    }
  }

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
                  ? KeyedSubtree(
                      key: ValueKey(_tabRevisions[index]),
                      child: _screens[index],
                    )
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
            label: 'Nutrição',
          ),
        ],
      ),
    );
  }
}
