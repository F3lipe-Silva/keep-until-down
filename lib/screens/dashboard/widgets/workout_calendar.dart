import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../theme/app_theme.dart';
import '../../../models/workout.dart';
import '../../../models/activity_modality.dart';
import '../../planos_de_treino/details/workout_detail_screen.dart';

class WorkoutCalendar extends StatefulWidget {
  final List<Workout> workouts;
  const WorkoutCalendar({super.key, required this.workouts});

  @override
  State<WorkoutCalendar> createState() => _WorkoutCalendarState();
}

class _WorkoutCalendarState extends State<WorkoutCalendar> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  Set<DateTime> get _workoutDays {
    return widget.workouts
        .map((w) => DateTime(w.date.year, w.date.month, w.date.day))
        .toSet();
  }

  List<Workout> _getWorkoutsForDay(DateTime day) {
    return widget.workouts
        .where(
          (w) =>
              w.date.year == day.year &&
              w.date.month == day.month &&
              w.date.day == day.day,
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  IconData _iconForModality(ActivityModality modality) {
    switch (modality) {
      case ActivityModality.run:
        return Icons.directions_run;
      case ActivityModality.treadmill:
        return Icons.speed;
      case ActivityModality.walk:
        return Icons.directions_walk;
      case ActivityModality.stationaryBike:
        return Icons.directions_bike;
      case ActivityModality.plank:
      case ActivityModality.gym:
        return Icons.fitness_center;
      case ActivityModality.jumpRope:
        return Icons.bolt;
      case ActivityModality.pushUp:
        return Icons.accessibility_new;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dayWorkouts = _selectedDay != null
        ? _getWorkoutsForDay(_selectedDay!)
        : <Workout>[];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          TableCalendar(
            firstDay: DateTime(2024),
            lastDay: DateTime.now().add(const Duration(days: 365)),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) =>
                _selectedDay != null && isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              selectedDecoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              markerDecoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              todayTextStyle: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
              selectedTextStyle: const TextStyle(
                color: AppColors.onPrimaryFixed,
                fontWeight: FontWeight.bold,
              ),
              defaultTextStyle: const TextStyle(color: AppColors.primary),
              weekendTextStyle: const TextStyle(color: AppColors.primary),
              outsideTextStyle: TextStyle(
                color: AppColors.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: const TextStyle(
                fontFamily: 'Anybody',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
              leftChevronIcon: const Icon(
                Icons.chevron_left,
                color: AppColors.primaryContainer,
              ),
              rightChevronIcon: const Icon(
                Icons.chevron_right,
                color: AppColors.primaryContainer,
              ),
              headerPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
            daysOfWeekStyle: const DaysOfWeekStyle(
              weekdayStyle: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              weekendStyle: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, date, events) {
                if (_workoutDays.contains(date)) {
                  return Center(
                    child: Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(top: 20),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                }
                return null;
              },
            ),
          ),
          const Divider(color: AppColors.outlineVariant, height: 1),
          if (dayWorkouts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${dayWorkouts.length} ${dayWorkouts.length == 1 ? 'atividade' : 'atividades'}',
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(dayWorkouts.length, (idx) {
                    final w = dayWorkouts[idx];
                    final minutes = (w.totalSeconds / 60).toStringAsFixed(0);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) =>
                                    WorkoutDetailScreen(workout: w),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 4,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryContainer
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    _iconForModality(w.modality),
                                    size: 18,
                                    color: AppColors.primaryContainer,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        w.title,
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$minutes min',
                                        style: TextStyle(
                                          color: AppColors.onSurfaceVariant
                                              .withValues(alpha: 0.7),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  color: AppColors.outlineVariant,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 14,
                    color: AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Nenhuma atividade neste dia',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
