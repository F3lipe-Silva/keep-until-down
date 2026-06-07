import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'navigation/main_navigation.dart';
import 'repositories/workout_repository.dart';
import 'repositories/profile_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ProfileRepository().load();
  await WorkoutRepository().loadWorkouts();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stride Pro',
      theme: AppTheme.darkTheme,
      home: const MainNavigation(),
    );
  }
}
