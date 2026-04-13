import 'package:flutter/material.dart';

class AppColors {
  static const Color orange = Color.fromRGBO(219, 115, 42, 1.0);
  static const Color blue = Color.fromRGBO(17, 34, 62, 1.0);
}

ThemeData appTheme = ThemeData(
  primaryColor: AppColors.orange,
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSwatch().copyWith(
    primary: AppColors.orange,
    secondary: AppColors.blue,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.orange,
    foregroundColor: Colors.white,
  ),
  buttonTheme: ButtonThemeData(
    buttonColor: AppColors.orange,
    textTheme: ButtonTextTheme.primary,
  ),
);
