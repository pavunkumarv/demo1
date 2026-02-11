import 'package:flutter/material.dart';

// Centralized ThemeData for Material 3 and consistent colors
final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
  visualDensity: VisualDensity.adaptivePlatformDensity,
  brightness: Brightness.light,
);
