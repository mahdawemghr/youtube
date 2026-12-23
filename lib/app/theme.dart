import 'package:material_ui/material_ui.dart';

/// Brand accent.
const Color kAccent = Color(0xFF14B8A6);

class AppTheme {
  static ThemeData get dark => _build(
        const ColorScheme.dark(
          primary: kAccent,
          onPrimary: Color(0xFF04211D),
          surface: Color(0xFF0F0F0F),
          onSurface: Color(0xFFF1F1F1),
          onSurfaceVariant: Color(0xFFAAAAAA),
          surfaceContainerHighest: Color(0xFF272727),
          surfaceContainerHigh: Color(0xFF212121),
          outlineVariant: Color(0xFF3F3F3F),
          error: Color(0xFFFF6B6B),
        ),
      );

  static ThemeData get light => _build(
        const ColorScheme.light(
          primary: kAccent,
          onPrimary: Color(0xFF04211D),
          surface: Colors.white,
          onSurface: Color(0xFF0F0F0F),
          onSurfaceVariant: Color(0xFF606060),
          surfaceContainerHighest: Color(0xFFF2F2F2),
          surfaceContainerHigh: Color(0xFFF7F7F7),
          outlineVariant: Color(0xFFE0E0E0),
          error: Color(0xFFCC0000),
        ),
      );

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkRipple.splashFactory,
    );
    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        height: 56,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 10, color: scheme.onSurface),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 0.5),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        showDragHandle: true,
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 2.5,
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
        inactiveTrackColor: Colors.white24,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: SliderComponentShape.noOverlay,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
