import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Helper para exibir o seletor de horário (24h) estilizado com a paleta Saiyajin.
class SaiyajinTimePicker {
  SaiyajinTimePicker._();

  static Future<TimeOfDay?> show({
    required BuildContext context,
    required TimeOfDay initialTime,
    String helpText = 'HORÁRIO DE INÍCIO DO TREINO',
  }) {
    return showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: helpText,
      cancelText: 'CANCELAR',
      confirmText: 'CONFIRMAR',
      hourLabelText: 'Hora',
      minuteLabelText: 'Minuto',
      builder: (context, child) {
        final baseTheme = Theme.of(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: Theme(
            data: baseTheme.copyWith(
              colorScheme: const ColorScheme.dark(
                primary: AppColors.primary,
                onPrimary: AppColors.background,
                surface: AppColors.surface,
                onSurface: AppColors.textLight,
                secondary: AppColors.accent,
                onSecondary: AppColors.background,
              ),
              timePickerTheme: TimePickerThemeData(
                backgroundColor: AppColors.surface,
                dialBackgroundColor: AppColors.background,
                dialHandColor: AppColors.primary,
                dialTextColor: WidgetStateColor.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return AppColors.background;
                  }
                  return AppColors.textLight;
                }),
                hourMinuteColor: WidgetStateColor.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return AppColors.primary.withValues(alpha: 0.22);
                  }
                  return AppColors.background;
                }),
                hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return AppColors.primary;
                  }
                  return AppColors.textLight;
                }),
                entryModeIconColor: AppColors.primary,
                helpTextStyle: const TextStyle(
                  color: AppColors.textDimmed,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
              ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}
