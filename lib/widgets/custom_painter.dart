import 'package:flutter/material.dart';

class BackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.blue[900]!, Colors.blue[300]!.withOpacity(0.7)],
        center: const Alignment(0.2, -0.6),
        radius: 1.0,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height * 0.4);
    path.quadraticBezierTo(size.width * 0.3, size.height * 0.2, size.width * 0.5, size.height * 0.4);
    path.quadraticBezierTo(size.width * 0.7, size.height * 0.6, size.width, size.height * 0.4);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);

    final wavePaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    for (int i = 0; i < 3; i++) {
      final wavePath = Path();
      wavePath.moveTo(0, size.height * 0.5 + i * 20);
      wavePath.quadraticBezierTo(size.width * 0.25, size.height * 0.45 + i * 20, size.width * 0.5, size.height * 0.5 + i * 20);
      wavePath.quadraticBezierTo(size.width * 0.75, size.height * 0.55 + i * 20, size.width, size.height * 0.5 + i * 20);
      canvas.drawPath(wavePath, wavePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}