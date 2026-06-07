import 'package:flutter/material.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/planos_de_treino/planos_de_treino_screen.dart';
import '../screens/academia/academia_screen.dart';
import '../screens/perfil/perfil_screen.dart';
import '../theme/app_theme.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const PlanosDeTreinoScreen(), // Cardio: Quick Activity, Plans, Challenges
    const AcademiaScreen(),       // Gym: Workout Sheets, Library, Sessions
    const PerfilScreen(),         // Profile: History, Stats, Personal Records
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: AppColors.surfaceContainerHigh,
        indicatorColor: AppColors.primaryContainer,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.speed), label: 'Cardio'),
          NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Academia'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
