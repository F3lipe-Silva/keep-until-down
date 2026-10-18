import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF121317);
  static const Color primary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFC3F400);
  static const Color surfaceContainer = Color(0xFF1E1F23);
  static const Color surfaceContainerHigh = Color(0xFF292A2E);
  static const Color onSurfaceVariant = Color(0xFFC4C9AC);
  static const Color outlineVariant = Color(0xFF444933);
  static const Color surfaceContainerHighest = Color(0xFF343539);
  static const Color surfaceVariant = Color(0xFF343539);
  static const Color surfaceContainerLow = Color(0xFF1A1B1F);
  static const Color onSurface = Color(0xFFE3E2E7);
  static const Color onPrimaryFixed = Color(0xFF161E00);
}

class AppTheme {
  static const double dialogRadius = 28;
  static const double fieldRadius = 16;

  static ThemeData get darkTheme {
    const dialogShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(dialogRadius)),
      side: BorderSide(color: AppColors.outlineVariant),
    );
    const sheetShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(dialogRadius)),
    );
    const menuShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(20)),
      side: BorderSide(color: AppColors.outlineVariant),
    );
    const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
    );
    const buttonStyle = ButtonStyle(
      shape: WidgetStatePropertyAll(buttonShape),
      minimumSize: WidgetStatePropertyAll(Size(0, 44)),
    );
    const fieldShape = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(fieldRadius)),
      borderSide: BorderSide(color: AppColors.outlineVariant),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        primaryContainer: AppColors.primaryContainer,
        surface: AppColors.background,
        surfaceContainer: AppColors.surfaceContainer,
        surfaceContainerHigh: AppColors.surfaceContainerHigh,
        outlineVariant: AppColors.outlineVariant,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        onPrimaryFixed: AppColors.onPrimaryFixed,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: dialogShape,
        insetPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        titleTextStyle: TextStyle(
          fontFamily: 'Anybody',
          fontSize: 21,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          height: 1.45,
          color: AppColors.onSurfaceVariant,
        ),
        actionsPadding: EdgeInsets.fromLTRB(16, 4, 16, 16),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceContainerHigh,
        modalBackgroundColor: AppColors.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Color(0xCC08090C),
        shape: sheetShape,
        clipBehavior: Clip.antiAlias,
        dragHandleColor: AppColors.onSurfaceVariant,
        dragHandleSize: Size(36, 4),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: menuShape,
        elevation: 10,
        textStyle: TextStyle(color: AppColors.onSurface, fontSize: 14),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(
            AppColors.surfaceContainerHigh,
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: const WidgetStatePropertyAll(menuShape),
          elevation: const WidgetStatePropertyAll(10),
        ),
      ),
      elevatedButtonTheme: const ElevatedButtonThemeData(style: buttonStyle),
      filledButtonTheme: const FilledButtonThemeData(style: buttonStyle),
      outlinedButtonTheme: const OutlinedButtonThemeData(style: buttonStyle),
      textButtonTheme: const TextButtonThemeData(style: buttonStyle),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.surfaceContainer,
        selectedColor: AppColors.primaryContainer,
        disabledColor: AppColors.surfaceContainerLow,
        shape: buttonShape,
        side: BorderSide(color: AppColors.outlineVariant),
        showCheckmark: false,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceContainer,
        border: fieldShape,
        enabledBorder: fieldShape,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(fieldRadius)),
          borderSide: BorderSide(color: AppColors.primaryContainer, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(fieldRadius)),
          borderSide: BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(fieldRadius)),
          borderSide: BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        floatingLabelStyle: TextStyle(color: AppColors.primaryContainer),
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: AppColors.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: dialogShape,
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: dialogShape,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceContainerHighest,
        contentTextStyle: TextStyle(color: AppColors.onSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontFamily: 'Anybody',
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
          letterSpacing: -0.5,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          color: AppColors.onSurfaceVariant,
        ),
        labelSmall: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}
