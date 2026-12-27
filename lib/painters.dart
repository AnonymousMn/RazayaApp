part of 'main.dart';

class _HeaderArtworkPainter extends CustomPainter {
  const _HeaderArtworkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFE7F8E8), Color(0xFFC9EDC8)],
        begin: Alignment.centerLeft,
        end: Alignment.topRight,
      ).createShader(rect);
    canvas.drawRect(rect, background);

    final skylinePaint = Paint()..color = const Color(0xFF9ED3B4);
    final skyline = <Rect>[
      Rect.fromLTWH(size.width * .58, 53, 14, 38),
      Rect.fromLTWH(size.width * .63, 43, 19, 50),
      Rect.fromLTWH(size.width * .69, 58, 14, 33),
      Rect.fromLTWH(size.width * .74, 34, 18, 58),
      Rect.fromLTWH(size.width * .80, 52, 15, 41),
      Rect.fromLTWH(size.width * .85, 44, 19, 48),
    ];
    for (final building in skyline) {
      canvas.drawRect(building, skylinePaint);
      final windowPaint = Paint()..color = const Color(0xFFC7E9D1);
      for (var y = building.top + 6; y < building.bottom - 3; y += 9) {
        canvas.drawRect(Rect.fromLTWH(building.left + 4, y, 3, 4), windowPaint);
        if (building.width > 16) {
          canvas.drawRect(
            Rect.fromLTWH(building.left + 11, y, 3, 4),
            windowPaint,
          );
        }
      }
    }

    final towerPaint = Paint()..color = const Color(0xFF69B981);
    canvas.drawRect(Rect.fromLTWH(size.width * .76, 19, 3, 74), towerPaint);
    canvas.drawCircle(Offset(size.width * .76 + 1.5, 18), 2.5, towerPaint);

    final hillPaint = Paint()..color = const Color(0xFF6AC34C);
    final hill = Path()
      ..moveTo(size.width * .43, 101)
      ..quadraticBezierTo(size.width * .71, 74, size.width, 95)
      ..lineTo(size.width, 122)
      ..lineTo(size.width * .39, 122)
      ..close();
    canvas.drawPath(hill, hillPaint);

    final treePaint = Paint()..color = const Color(0xFF39A72B);
    for (var i = 0; i < 11; i++) {
      final x = size.width * .86 + (i % 4) * 13.0;
      final y = 44.0 + (i ~/ 4) * 16;
      canvas.drawCircle(Offset(x, y), 13 - (i % 3) * 2.0, treePaint);
    }

    final farWave = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    final wave = Path()
      ..moveTo(0, 108)
      ..quadraticBezierTo(size.width * .38, 91, size.width * .65, 118)
      ..quadraticBezierTo(size.width * .84, 134, size.width, 111);
    canvas.drawPath(wave, farWave);
    final greenWave = Paint()
      ..color = _green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawPath(wave, greenWave);
  }

  @override
  bool shouldRepaint(covariant _HeaderArtworkPainter oldDelegate) => false;
}

class _VanPainter extends CustomPainter {
  const _VanPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 154;
    canvas.save();
    canvas.scale(scale);

    final shadow = Paint()..color = const Color(0x33000000);
    canvas.drawOval(Rect.fromLTWH(12, 72, 131, 12), shadow);

    final bodyPaint = Paint()..color = const Color(0xFFF9FBF9);
    final body = Path()
      ..moveTo(12, 56)
      ..lineTo(21, 37)
      ..quadraticBezierTo(26, 30, 43, 29)
      ..lineTo(105, 28)
      ..quadraticBezierTo(121, 30, 133, 43)
      ..lineTo(144, 56)
      ..lineTo(144, 68)
      ..quadraticBezierTo(140, 74, 131, 74)
      ..lineTo(25, 74)
      ..quadraticBezierTo(14, 73, 12, 67)
      ..close();
    canvas.drawPath(body, bodyPaint);
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xFF3B4645)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final glassPaint = Paint()..color = const Color(0xFF637978);
    final windshield = Path()
      ..moveTo(98, 33)
      ..quadraticBezierTo(115, 34, 127, 48)
      ..lineTo(99, 48)
      ..close();
    canvas.drawPath(windshield, glassPaint);
    final sideWindow = Path()
      ..moveTo(56, 34)
      ..lineTo(91, 33)
      ..lineTo(95, 48)
      ..lineTo(50, 48)
      ..close();
    canvas.drawPath(sideWindow, glassPaint);
    canvas.drawLine(
      const Offset(48, 34),
      const Offset(44, 49),
      Paint()
        ..color = const Color(0xFF525D5C)
        ..strokeWidth = 1.3,
    );
    canvas.drawLine(
      const Offset(98, 33),
      const Offset(99, 68),
      Paint()
        ..color = const Color(0xFF697372)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      const Offset(52, 52),
      const Offset(134, 52),
      Paint()
        ..color = _lightGreen
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      const Offset(106, 57),
      const Offset(137, 57),
      Paint()
        ..color = const Color(0xFFBCC7C4)
        ..strokeWidth = 1,
    );
    canvas.drawRect(
      const Rect.fromLTWH(9, 55, 5, 8),
      Paint()..color = const Color(0xFFDB493B),
    );
    canvas.drawRect(
      const Rect.fromLTWH(141, 54, 4, 8),
      Paint()..color = const Color(0xFFFFD75E),
    );

    final wheelPaint = Paint()..color = const Color(0xFF202424);
    final hubPaint = Paint()..color = const Color(0xFFCFD4D2);
    for (final x in [39.0, 119.0]) {
      canvas.drawCircle(Offset(x, 70), 11, wheelPaint);
      canvas.drawCircle(Offset(x, 70), 5, hubPaint);
    }

    final logo = TextPainter(
      text: const TextSpan(
        text: 'MySkoller',
        style: TextStyle(
          color: _green,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          fontStyle: FontStyle.italic,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    logo.paint(canvas, const Offset(103, 60));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VanPainter oldDelegate) => false;
}
