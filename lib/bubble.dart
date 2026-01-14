import 'package:flutter/material.dart';

class Bubble {
  final String symbol;
  final double performance;
  double x;
  double y;
  double vx;
  double vy;
  double radius;

  // Cached rendering objects
  static const double gradientThreshold = 20.0;
  bool get usesGradient => radius >= gradientThreshold;

  // Shader cache
  Shader? _cachedFillShader;
  double? _lastCachedRadius;
  Color? _lastCachedColor;
  double? _lastCenterOpacity;
  double? _lastEdgeOpacity;

  // Reusable Paint objects
  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _borderPaint = Paint()..style = PaintingStyle.stroke;

  // TextPainter cache
  TextPainter? _symbolPainter;
  TextPainter? _percentPainter;
  TextStyle? _lastSymbolStyle;
  TextStyle? _lastPercentStyle;
  String? _lastPercentText;

  // TextStyle cache
  TextStyle? _cachedSymbolStyle;
  TextStyle? _cachedPercentStyle;
  Color? _lastStyleColor;
  double? _lastSymbolFontSize;
  double? _lastPercentFontSize;

  Bubble({
    required this.symbol,
    required this.performance,
    required this.x,
    required this.y,
    required this.radius,
    this.vx = 0,
    this.vy = 0,
  });

  void updatePosition() {
    x += vx;
    y += vy;
  }

  bool containsPoint(double px, double py) {
    final dx = px - x;
    final dy = py - y;
    return (dx * dx + dy * dy) <= (radius * radius);
  }

  // Gradient shader caching
  Shader getGradientShader({
    required double radius,
    required Color baseColor,
    required double centerOpacity,
    required double edgeOpacity,
  }) {
    final radiusChanged =
        _lastCachedRadius == null || (radius - _lastCachedRadius!).abs() > 1.0;
    final colorChanged = _lastCachedColor != baseColor;
    final opacityChanged =
        _lastCenterOpacity != centerOpacity || _lastEdgeOpacity != edgeOpacity;

    if (_cachedFillShader == null ||
        radiusChanged ||
        colorChanged ||
        opacityChanged) {
      final gradient = RadialGradient(
        center: const Alignment(-0.2, -0.2),
        radius: 0.95,
        colors: [
          baseColor.withValues(alpha: centerOpacity),
          baseColor.withValues(alpha: edgeOpacity),
        ],
        stops: const [0.0, 1.0],
      );

      final unitRect = Rect.fromCircle(center: Offset.zero, radius: radius);
      _cachedFillShader = gradient.createShader(unitRect);
      _lastCachedRadius = radius;
      _lastCachedColor = baseColor;
      _lastCenterOpacity = centerOpacity;
      _lastEdgeOpacity = edgeOpacity;
    }

    return _cachedFillShader!;
  }

  Paint getFillPaint({
    required Color baseColor,
    required double centerOpacity,
    required double edgeOpacity,
  }) {
    _fillPaint.shader = getGradientShader(
      radius: radius,
      baseColor: baseColor,
      centerOpacity: centerOpacity,
      edgeOpacity: edgeOpacity,
    );
    return _fillPaint;
  }

  Paint getBorderPaint({required Color color, required double strokeWidth}) {
    _borderPaint
      ..color = color
      ..strokeWidth = strokeWidth;
    return _borderPaint;
  }

  // TextStyle caching
  TextStyle getSymbolStyle({required Color color, required double fontSize}) {
    if (_cachedSymbolStyle == null ||
        _lastStyleColor != color ||
        _lastSymbolFontSize != fontSize) {
      _cachedSymbolStyle = TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
      );
      _lastStyleColor = color;
      _lastSymbolFontSize = fontSize;
    }
    return _cachedSymbolStyle!;
  }

  TextStyle getPercentStyle({required Color color, required double fontSize}) {
    if (_cachedPercentStyle == null ||
        _lastStyleColor != color ||
        _lastPercentFontSize != fontSize) {
      _cachedPercentStyle = TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
      );
      _lastPercentFontSize = fontSize;
    }
    return _cachedPercentStyle!;
  }

  // TextPainter caching
  TextPainter getSymbolPainter(TextStyle style) {
    if (_symbolPainter == null || _lastSymbolStyle != style) {
      _symbolPainter?.dispose();
      _symbolPainter = TextPainter(
        text: TextSpan(text: symbol, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      _lastSymbolStyle = style;
    }
    return _symbolPainter!;
  }

  TextPainter getPercentPainter(String text, TextStyle style) {
    if (_percentPainter == null ||
        _lastPercentText != text ||
        _lastPercentStyle != style) {
      _percentPainter?.dispose();
      _percentPainter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      _lastPercentText = text;
      _lastPercentStyle = style;
    }
    return _percentPainter!;
  }

  void dispose() {
    _cachedFillShader = null;
    _symbolPainter?.dispose();
    _percentPainter?.dispose();
  }
}
