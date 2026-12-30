import 'package:material_ui/material_ui.dart';
import 'package:flutter_better_pickers/src/config/picker_style.dart';

class ThemeGenerator {
  // Create custom theme using user-supplied base color or default
  static ThemeData generateTheme({required PickerStyle style}) {
    final isDark = style.backgroundColor.computeLuminance() < 0.5;
    final seededScheme = ColorScheme.fromSeed(
      seedColor: style.primaryColor,
      brightness: isDark ? Brightness.dark : Brightness.light,
    );
    final colorScheme = seededScheme.copyWith(
      primary: style.primaryColor,
      onPrimary: style.confirmTextColor,
      secondary: style.primaryColor,
      surface: style.backgroundColor,
      onSurface: style.textColor,
    );
    return ThemeData(
      colorScheme: colorScheme,
      primaryColor: style.backgroundColor,
      scaffoldBackgroundColor: style.backgroundColor,
      canvasColor: style.backgroundColor,
      iconTheme: IconThemeData(color: style.iconColor),
      popupMenuTheme: PopupMenuThemeData(
        color: style.dropdownColor,
        textStyle: TextStyle(color: style.textColor),
      ),
      textTheme:
          ThemeData(brightness: isDark ? Brightness.dark : Brightness.light)
              .textTheme
              .apply(bodyColor: style.textColor, displayColor: style.textColor),
    );
  }
}
