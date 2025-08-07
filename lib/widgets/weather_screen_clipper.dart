import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class LivingWatercolorPainter extends CustomPainter {
  final Animation<double> animation;
  final Random random;

  // Parameters to control the "painting" based on weather.
  // In a real app, these would be passed in based on weather data.
  final List<Color> weatherColors;
  final String weatherType; // e.g., "sunny", "rainy", "cloudy"

  // Pre-calculated properties for the paper texture and paint points.
  final List<_PaperGrain> _paperGrains;
  final List<_PaintPoint> _paintPoints;

  LivingWatercolorPainter({
    required this.animation,
    this.weatherColors = const [Color(0xfff8eec9), Color(0xffa7c8e8), Color(0xfff5d491)], // Default to a sunny day
    this.weatherType = "sunny",
  })  : random = Random(1234), // Fixed seed for consistency
        _paperGrains = List.generate(100, (i) => _PaperGrain(Random(i))),
        _paintPoints = List.generate(weatherColors.length, (i) => _PaintPoint(Random(i + 50))),
        super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw the base paper texture. This gives it an organic feel.
    _drawPaperTexture(canvas, size);

    // 2. Create the watercolor "bleed" effect using a gradient mesh.
    // This is the core of the watercolor look.
    _drawWatercolorMesh(canvas, size);

    // 3. Add dynamic, weather-specific effects like sun rays or rain drips.
    _drawWeatherEffects(canvas, size);
  }

  void _drawPaperTexture(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xfffdfaf5);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    // Add subtle, random grains to simulate paper.
    for (final grain in _paperGrains) {
      grain.draw(canvas, size, Paint());
    }
  }

  void _drawWatercolorMesh(Canvas canvas, Size size) {
    final List<Offset> vertices = [];
    final List<Color> colors = [];
    final List<int> indices = [];

    const int gridSize = 10; // 10x10 grid for the mesh

    // Create a grid of points. Each point will move slightly.
    for (int i = 0; i <= gridSize; i++) {
      for (int j = 0; j <= gridSize; j++) {
        final x = j / gridSize;
        final y = i / gridSize;

        // Animate the point's position for a "breathing" effect
        final animatedX = x + sin(animation.value * 2 * pi + (j * 0.5)) * 0.02;
        final animatedY = y + cos(animation.value * 2 * pi + (i * 0.3)) * 0.02;
        vertices.add(Offset(animatedX * size.width, animatedY * size.height));

        // Determine the color of the vertex by blending the main weather colors.
        // The color is stronger near its designated "paint point".
        double totalInfluence = 0;
        double r = 0, g = 0, b = 0;

        for (int k = 0; k < _paintPoints.length; k++) {
          final point = _paintPoints[k];
          final color = weatherColors[k];

          final distance = (point.getAnimatedPosition(size, animation.value) - Offset(x, y)).distance;
          final influence = 1 / (pow(distance, 1.5) + 0.01);

          r += color.red * influence;
          g += color.green * influence;
          b += color.blue * influence;
          totalInfluence += influence;
        }

        colors.add(Color.fromRGBO((r / totalInfluence).round(), (g / totalInfluence).round(), (b / totalInfluence).round(), 1.0));
      }
    }

    // Create triangles for the mesh grid.
    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        final index = i * (gridSize + 1) + j;
        indices.addAll([index, index + 1, index + gridSize + 1]);
        indices.addAll([index + 1, index + gridSize + 2, index + gridSize + 1]);
      }
    }

    final ui.Vertices mesh = ui.Vertices(
      VertexMode.triangles,
      vertices,
      colors: colors,
      indices: indices,
    );

    // Draw the mesh with a soft blend mode to enhance the watercolor effect.
    canvas.drawVertices(mesh, BlendMode.multiply, Paint());
  }

  void _drawWeatherEffects(Canvas canvas, Size size) {
    if (weatherType == "sunny") {
      final sunPaint = Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.2, size.height * 0.2),
          size.width * 0.4,
          [Colors.white.withOpacity(0.4), Colors.transparent],
        );
      canvas.drawCircle(Offset(size.width * 0.2, size.height * 0.2), size.width * 0.4, sunPaint);
    }
    else if (weatherType == "rainy") {
      // Animate drips down the screen
      for (int i = 0; i < 30; i++) {
        final dripRandom = Random(i);
        final progress = (animation.value + (dripRandom.nextDouble() * 0.5)) % 1.0;

        final startX = dripRandom.nextDouble() * size.width;
        final startY = -50.0;
        final endY = progress * (size.height + 50);

        final paint = Paint()
          ..color = weatherColors.first.withOpacity(0.5)
          ..strokeWidth = 1.5 + dripRandom.nextDouble() * 2
          ..strokeCap = StrokeCap.round;

        canvas.drawLine(Offset(startX, startY), Offset(startX, endY), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant LivingWatercolorPainter oldDelegate) => true;
}

// Helper class for a single grain on the paper texture.
class _PaperGrain {
  final double x, y, size;
  final Color color;

  _PaperGrain(Random random)
      : x = random.nextDouble(),
        y = random.nextDouble(),
        size = random.nextDouble() * 1.2 + 0.5,
        color = Color.fromARGB(
            random.nextInt(10) + 5, 0, 0, 0); // Very faint black

  void draw(Canvas canvas, Size size, Paint paint) {
    paint.color = color;
    canvas.drawCircle(Offset(x * size.width, y * size.height), this.size, paint);
  }
}

// Helper class representing where a blob of paint is "dropped" on the canvas.
class _PaintPoint {
  final double initialX, initialY;
  final double speedX, speedY, phaseX, phaseY;

  _PaintPoint(Random random)
      : initialX = random.nextDouble(),
        initialY = random.nextDouble(),
        speedX = random.nextDouble() * 2 + 1,
        speedY = random.nextDouble() * 2 + 1,
        phaseX = random.nextDouble() * 2 * pi,
        phaseY = random.nextDouble() * 2 * pi;

  // The point moves subtly to create the "blooming" effect.
  Offset getAnimatedPosition(Size size, double animationValue) {
    final x = initialX + sin(animationValue * 2 * pi * speedX + phaseX) * 0.1;
    final y = initialY + cos(animationValue * 2 * pi * speedY + phaseY) * 0.1;
    return Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
  }
}
