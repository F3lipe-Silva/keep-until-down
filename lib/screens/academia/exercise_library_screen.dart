import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'widgets/exercise_library_view.dart';

class ExerciseLibraryScreen extends StatelessWidget {
  final bool selectMode;
  const ExerciseLibraryScreen({super.key, this.selectMode = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: Text(
          selectMode ? 'SELECIONAR EXERCÍCIO' : 'BIBLIOTECA DE EXERCÍCIOS',
          style: const TextStyle(
            fontFamily: 'Anybody',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ),
      body: ExerciseLibraryView(selectMode: selectMode),
    );
  }
}
