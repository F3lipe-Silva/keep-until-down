import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/workout_interval.dart';
import '../../models/activity_modality.dart';
import 'widgets/quick_activity_selector.dart';
import 'corrida_ativa_screen.dart';

class RunSetupScreen extends StatefulWidget {
  const RunSetupScreen({super.key});

  @override
  State<RunSetupScreen> createState() => _RunSetupScreenState();
}

class _RunSetupScreenState extends State<RunSetupScreen> {
  double _value = 30.0;
  bool _isDistanceMode = false;
  ActivityModality _selectedModality = ActivityModality.run;

  @override
  Widget build(BuildContext context) {
    final isBike = _selectedModality == ActivityModality.stationaryBike;
    String btnText = 'INICIAR CORRIDA';
    String titleText = 'CONFIGURAR ATIVIDADE';
    IconData headerIcon = Icons.directions_run;

    if (_selectedModality == ActivityModality.walk) {
      btnText = 'INICIAR CAMINHADA';
      headerIcon = Icons.directions_walk;
    } else if (_selectedModality == ActivityModality.stationaryBike) {
      btnText = 'INICIAR PEDALADA';
      headerIcon = Icons.directions_bike;
    } else if (_selectedModality == ActivityModality.treadmill) {
      btnText = 'INICIAR ESTEIRA';
      headerIcon = Icons.speed;
    } else if (_selectedModality == ActivityModality.jumpRope) {
      btnText = 'INICIAR PULAR CORDA';
      headerIcon = Icons.bolt;
    } else if (_selectedModality == ActivityModality.plank) {
      btnText = 'INICIAR PRANCHA';
      headerIcon = Icons.hourglass_bottom;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: Text(
          titleText,
          style: const TextStyle(
            fontFamily: 'Anybody',
            fontWeight: FontWeight.w900,
            fontSize: 20,
            color: AppColors.primaryContainer,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Modality Selector
                QuickActivitySelector(
                  selected: _selectedModality,
                  onSelected: (modality) => setState(() {
                    _selectedModality = modality;
                    if (quickActivityUsesTimeOnly(modality)) {
                      _isDistanceMode = false;
                      _value = 30;
                    }
                  }),
                ),
                const SizedBox(height: 48),

                Icon(headerIcon, size: 80, color: AppColors.onSurfaceVariant),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${_value.toInt()} ${_isDistanceMode ? 'KM' : 'MIN'}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 52,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'JetBrains Mono',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                if (quickActivityUsesTimeOnly(_selectedModality))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Text(
                      _selectedModality == ActivityModality.treadmill
                          ? 'Esteira por tempo e sem GPS. Informe a distância exibida no equipamento ao concluir.'
                          : isBike
                          ? 'Ciclismo indoor por tempo. Informe a distância manualmente ao concluir.'
                          : 'Atividade indoor por tempo, sem necessidade de GPS.',
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  SwitchListTile(
                    title: Text(
                      _isDistanceMode ? 'Modo Distância' : 'Modo Tempo',
                      style: const TextStyle(color: AppColors.onSurfaceVariant),
                    ),
                    value: _isDistanceMode,
                    activeThumbColor: AppColors.primaryContainer,
                    onChanged: (value) {
                      setState(() {
                        _isDistanceMode = value;
                        _value = value ? 5.0 : 30.0;
                      });
                    },
                  ),

                const SizedBox(height: 32),
                Slider(
                  value: _value,
                  min: _isDistanceMode ? 1 : 5,
                  max: _isDistanceMode ? 42 : 120,
                  divisions: _isDistanceMode ? 41 : 23,
                  activeColor: AppColors.primaryContainer,
                  inactiveColor: AppColors.surfaceContainerHigh,
                  onChanged: (value) {
                    setState(() {
                      _value = value;
                    });
                  },
                ),

                const SizedBox(height: 48),
                ElevatedButton(
                  onPressed: () {
                    String workoutTitle = 'Corrida Livre';
                    if (_selectedModality == ActivityModality.walk) {
                      workoutTitle = 'Caminhada Livre';
                    } else if (_selectedModality ==
                        ActivityModality.stationaryBike) {
                      workoutTitle = 'Bicicleta Ergométrica';
                    } else if (_selectedModality ==
                        ActivityModality.treadmill) {
                      workoutTitle = 'Esteira Livre';
                    } else if (_selectedModality == ActivityModality.jumpRope) {
                      workoutTitle = 'Pular Corda Livre';
                    } else if (_selectedModality == ActivityModality.plank) {
                      workoutTitle = 'Prancha Livre';
                    }

                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => CorridaAtivaScreen(
                          title: workoutTitle,
                          modality: _selectedModality,
                          intervals: [
                            _isDistanceMode
                                ? WorkoutInterval(
                                    type: ActivityType.run,
                                    distanceKm: _value,
                                  )
                                : WorkoutInterval(
                                    type:
                                        _selectedModality !=
                                            ActivityModality.walk
                                        ? ActivityType.run
                                        : ActivityType.walk,
                                    durationSeconds: (_value * 60).toInt(),
                                  ),
                          ],
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryFixed,
                    minimumSize: const Size(double.infinity, 64),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    btnText,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
