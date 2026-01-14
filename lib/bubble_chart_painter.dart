import 'dart:math';
import 'package:flutter/material.dart';
import 'bubble.dart';
import 'bubble_physics.dart';

class BubbleChartPainter extends CustomPainter {
  final List<Bubble> bubbles;
  final BubblePhysics physics;

  BubbleChartPainter({
    required this.bubbles,
    required this.physics,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bubbles.isEmpty) {
      debugPrint('WARNING: No bubbles to paint!');
      return;
    }

    for (final bubble in bubbles) {
      _drawBubble(canvas, bubble);
    }
  }

  void _drawBubble(Canvas canvas, Bubble bubble) {
    final baseColor = _getBubbleColor(bubble.performance);

    const fillCenterOpacity = 0.7;
    const fillEdgeOpacity = 0.3;
    const borderOpacity = 0.6;
    const borderWidth = 2.0;

    canvas.save();
    canvas.translate(bubble.x, bubble.y);

    // Draw fill
    final Paint fillPaint;
    if (bubble.usesGradient) {
      fillPaint = bubble.getFillPaint(
        baseColor: baseColor,
        centerOpacity: fillCenterOpacity,
        edgeOpacity: fillEdgeOpacity,
      );
    } else {
      fillPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = baseColor.withValues(alpha: 0.5);
    }

    canvas.drawCircle(Offset.zero, bubble.radius, fillPaint);

    // Draw border
    final borderPaint = bubble.getBorderPaint(
      color: baseColor.withValues(alpha: borderOpacity),
      strokeWidth: borderWidth,
    );
    canvas.drawCircle(Offset.zero, bubble.radius, borderPaint);

    // Draw text
    if (bubble.radius >= 12) {
      _drawBubbleText(canvas, bubble, Offset.zero);
    }

    canvas.restore();
  }

  void _drawBubbleText(Canvas canvas, Bubble bubble, Offset center) {
    final symbolSize = _getScaledFontSize(
      radius: bubble.radius,
      minRadius: 18,
      maxRadius: 60,
      minFontSize: 8,
      maxFontSize: 24,
    );

    final showPercentage = bubble.radius >= 18;

    // Symbol text
    const textColor = Colors.white;
    final symbolStyle = bubble.getSymbolStyle(
      color: textColor,
      fontSize: symbolSize,
    );

    final symbolPainter = bubble.getSymbolPainter(symbolStyle);

    if (symbolPainter.width > bubble.radius * 1.6) {
      return;
    }

    final symbolOffset = showPercentage
        ? Offset(
            center.dx - symbolPainter.width / 2,
            center.dy - symbolPainter.height / 2 - bubble.radius * 0.12,
          )
        : Offset(
            center.dx - symbolPainter.width / 2,
            center.dy - symbolPainter.height / 2,
          );
    symbolPainter.paint(canvas, symbolOffset);

    // Percentage text
    if (showPercentage) {
      final percentSize = symbolSize * 0.7;
      final percentColor = _getBubbleColor(bubble.performance);
      final percentStyle = bubble.getPercentStyle(
        color: percentColor,
        fontSize: percentSize,
      );

      final percentText =
          '${bubble.performance >= 0 ? '+' : ''}${bubble.performance.toStringAsFixed(1)}%';

      final percentPainter =
          bubble.getPercentPainter(percentText, percentStyle);

      final percentOffset = Offset(
        center.dx - percentPainter.width / 2,
        center.dy + bubble.radius * 0.1,
      );
      percentPainter.paint(canvas, percentOffset);
    }
  }

  double _getScaledFontSize({
    required double radius,
    required double minRadius,
    required double maxRadius,
    required double minFontSize,
    required double maxFontSize,
  }) {
    if (radius <= minRadius) return minFontSize;
    if (radius >= maxRadius) return maxFontSize;

    final normalizedRadius = (radius - minRadius) / (maxRadius - minRadius);
    final scaleFactor = sqrt(normalizedRadius);

    return minFontSize + scaleFactor * (maxFontSize - minFontSize);
  }

  Color _getBubbleColor(double performance) {
    if (performance > 0) {
      return Colors.green.shade400;
    } else if (performance < 0) {
      return Colors.red.shade400;
    }
    return Colors.grey;
  }

  @override
  bool shouldRepaint(covariant BubbleChartPainter oldDelegate) {
    return physics.needsRepaint;
  }
}
