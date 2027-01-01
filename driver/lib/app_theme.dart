import 'dart:ui';

import 'package:material_ui/material_ui.dart';

const green = Color(0xff2869b2);
const dark = Color(0xff17324f);
const muted = Color(0xff647386);
const surface = Color(0xfff7f3e9);

ThemeData buildAppTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green),
  scaffoldBackgroundColor: surface,
  appBarTheme: AppBarTheme(
    backgroundColor: Colors.white.withValues(alpha: 0.62),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
  ),
  inputDecorationTheme: InputDecorationTheme(
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: dark.withValues(alpha: 0.12)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: green, width: 1.5),
    ),
    filled: true,
    fillColor: Colors.white.withValues(alpha: 0.62),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: const StadiumBorder(),
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      shape: const StadiumBorder(),
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      side: BorderSide(color: green.withValues(alpha: 0.45)),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(shape: const StadiumBorder()),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: Colors.white.withValues(alpha: 0.9),
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
  ),
);

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
      child: Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xfffffdf7).withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
          boxShadow: [
            BoxShadow(
              color: dark.withValues(alpha: 0.06),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: child,
      ),
    ),
  );
}

class AppGlassBackground extends StatelessWidget {
  const AppGlassBackground({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xfffffdf7), Color(0xfff2efe5), Color(0xfff8f5ed)],
      ),
    ),
    child: CustomPaint(
      painter: FractalMazePainter(
        color: green.withValues(alpha: 0.04),
        strokeWidth: 1.1,
      ),
      child: const SizedBox.expand(),
    ),
  );
}

class FractalMazePainter extends CustomPainter {
  const FractalMazePainter({required this.color, this.strokeWidth = 1.2});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final marginX = size.width * 0.045;
    final marginY = size.height * 0.08;
    final horizontal = size.width - marginX * 2;
    final vertical = size.height - marginY * 2;
    final path = Path();
    var started = false;

    void hilbert(
      int level,
      double x,
      double y,
      double xi,
      double xj,
      double yi,
      double yj,
    ) {
      if (level == 0) {
        final point = Offset(x + (xi + yi) / 2, y + (xj + yj) / 2);
        if (started) {
          path.lineTo(point.dx, point.dy);
        } else {
          path.moveTo(point.dx, point.dy);
          started = true;
        }
        return;
      }

      hilbert(level - 1, x, y, yi / 2, yj / 2, xi / 2, xj / 2);
      hilbert(
        level - 1,
        x + xi / 2,
        y + xj / 2,
        xi / 2,
        xj / 2,
        yi / 2,
        yj / 2,
      );
      hilbert(
        level - 1,
        x + xi / 2 + yi / 2,
        y + xj / 2 + yj / 2,
        xi / 2,
        xj / 2,
        yi / 2,
        yj / 2,
      );
      hilbert(
        level - 1,
        x + xi / 2 + yi,
        y + xj / 2 + yj,
        -yi / 2,
        -yj / 2,
        -xi / 2,
        -xj / 2,
      );
    }

    hilbert(3, marginX, marginY, horizontal, 0, 0, vertical);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(FractalMazePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
