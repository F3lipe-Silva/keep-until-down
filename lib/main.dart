import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'navigation/main_navigation.dart';
import 'repositories/workout_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/weekly_routine_repository.dart';
import 'repositories/goal_repository.dart';
import 'repositories/shoe_repository.dart';
import 'repositories/gym_repository.dart';
import 'repositories/custom_plan_repository.dart';
import 'repositories/nutrition_repository.dart';
import 'services/workout_background_service.dart';
import 'services/notification_service.dart';
import 'services/local_storage_service.dart';
import 'services/auth_service.dart';
import 'services/cloud_sync_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MyApp(initialization: _initializeApp()));
}

Future<void> _initializeApp() async {
  await LocalStorageService().initialize();
  // Restore a cached session before loading repositories so the correct local
  // scope (guest or user:<id>) is active from the first frame.
  await _safeInitialize('conta', AuthService().initialize);

  await Future.wait([
    _safeInitialize('notificações', NotificationService.initialize),
    _safeInitialize('serviço de treino', WorkoutBackgroundService.initialize),
    _safeInitialize('perfil', ProfileRepository().load),
    _safeInitialize('histórico de treinos', WorkoutRepository().loadWorkouts),
    _safeInitialize('rotina semanal', WeeklyRoutineRepository().load),
    _safeInitialize('metas', GoalRepository().loadGoal),
    _safeInitialize('tênis', ShoeRepository().loadShoes),
    _safeInitialize('academia', GymRepository().loadAll),
    _safeInitialize(
      'planos personalizados',
      CustomPlanRepository().loadCustomWorkouts,
    ),
    _safeInitialize('alimentação', NutritionRepository().load),
  ]);

  // Local storage stays the source of truth. When an account is connected,
  // every user-facing change schedules a debounced background sync.
  LocalStorageService().onLocalWrite = CloudSyncService().scheduleSync;
  AuthService().addListener(() {
    if (AuthService().isAuthenticated && !AuthService().isOfflineSession) {
      CloudSyncService().scheduleSync();
    }
  });
  CloudSyncService().scheduleSync();
}

Future<void> _safeInitialize(
  String label,
  Future<void> Function() operation,
) async {
  try {
    await operation();
  } catch (error) {
    debugPrint('Falha ao inicializar $label: $error');
  }
}

class MyApp extends StatelessWidget {
  final Future<void>? initialization;

  const MyApp({super.key, this.initialization});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stride Pro',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: initialization == null
          ? const MainNavigation()
          : _AppBootstrap(initialization: initialization!),
    );
  }
}

class _AppBootstrap extends StatelessWidget {
  final Future<void> initialization;

  const _AppBootstrap({required this.initialization});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Não foi possível carregar os dados locais. '
                    'Verifique o armazenamento do dispositivo antes de abrir o aplicativo novamente.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.done) {
          return const MainNavigation();
        }

        return const Scaffold(
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.fitness_center,
                    size: 48,
                    color: AppColors.primaryContainer,
                  ),
                  SizedBox(height: 18),
                  Text(
                    'STRIDE PRO',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 20),
                  SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.primaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
