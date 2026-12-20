import 'package:flutter/material.dart';

/// Central brand and semantic color tokens used across the application.
class AppTheme {
  AppTheme._();

  static const Color stone = Color(0xFFF1EFE7);
  static const Color graphite = Color(0xFF2B2B2B);
  static const Color lime = Color(0xFFD0F04A);

  static const Color background = stone;
  static const Color foreground = graphite;
  static const Color accent = lime;

  static const Color severityLow = Colors.blue;
  static const Color severityMedium = Colors.amber;
  static const Color severityHigh = Colors.orange;
  static const Color severityCritical = Colors.red;

  static const Color priorityLow = Colors.green;
  static const Color priorityMedium = Colors.amber;
  static const Color priorityHigh = Colors.orange;
  static const Color priorityCritical = Colors.red;

  static const Color statusPendingReview = Colors.blueGrey;
  static const Color statusVerified = Colors.blue;
  static const Color statusAssigned = Colors.indigo;
  static const Color statusInProgress = Colors.deepOrange;
  static const Color statusCompleted = Colors.green;
  static const Color statusRejectedDuplicate = Colors.red;

  static ThemeData get lightTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: lime,
      brightness: Brightness.light,
      surface: stone,
      primary: graphite,
      onPrimary: stone,
      secondary: lime,
      onSecondary: graphite,
      onSurface: graphite,
      error: Colors.red.shade800,
      onError: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: stone,
      appBarTheme: const AppBarTheme(
        backgroundColor: graphite,
        foregroundColor: stone,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: graphite.withValues(alpha: 0.1)),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: stone,
        selectedIconTheme: IconThemeData(color: graphite),
        unselectedIconTheme: IconThemeData(color: graphite),
        indicatorColor: lime,
        labelType: NavigationRailLabelType.all,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: graphite,
        indicatorColor: lime,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              color: states.contains(WidgetState.selected) ? graphite : stone,
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected) ? graphite : stone,
            )),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: lime,
          foregroundColor: graphite,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: graphite.withValues(alpha: 0.28)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: graphite, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: stone,
        selectedColor: lime,
        labelStyle: const TextStyle(color: graphite),
        side: BorderSide(color: graphite.withValues(alpha: 0.18)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerColor: graphite.withValues(alpha: 0.16),
      textTheme: ThemeData.light().textTheme.apply(
            bodyColor: graphite,
            displayColor: graphite,
          ),
    );
  }

  static Color severityColor(String severity) =>
      switch (severity.toLowerCase()) {
        'low' => severityLow,
        'medium' => severityMedium,
        'high' => severityHigh,
        'critical' => severityCritical,
        _ => graphite,
      };

  static Color priorityColor(String priority) =>
      switch (priority.toLowerCase()) {
        'low' => priorityLow,
        'medium' => priorityMedium,
        'high' => priorityHigh,
        'critical' => priorityCritical,
        _ => graphite,
      };

  static Color statusColor(String status) => switch (status) {
        'pending_review' => statusPendingReview,
        'verified' => statusVerified,
        'assigned' => statusAssigned,
        'in_progress' => statusInProgress,
        'completed' => statusCompleted,
        'rejected_duplicate' => statusRejectedDuplicate,
        _ => graphite,
      };
}
