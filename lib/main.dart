import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

void main() {
  runApp(const BubblePerfTestApp());
}

class BubblePerfTestApp extends StatelessWidget {
  const BubblePerfTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bubble Performance Test',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const BubblePerfTestPage(),
    );
  }
}

class BubblePerfTestPage extends StatefulWidget {
  const BubblePerfTestPage({super.key});

  @override
  State<BubblePerfTestPage> createState() => _BubblePerfTestPageState();
}

class _BubblePerfTestPageState extends State<BubblePerfTestPage>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  final BubblePhysics _physics = BubblePhysics();
  final GlobalKey _painterKey = GlobalKey();
  bool _isInitialized = false;
  bool _isRunning = false;
  BoxConstraints? _lastConstraints;

  // FPS tracking
  int _frameCount = 0;
  double _fps = 0;
  DateTime _lastFpsUpdate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (!_isInitialized) return;

    // Update physics
    _physics.update();

    // Update FPS counter
    _frameCount++;
    final now = DateTime.now();
    final diff = now.difference(_lastFpsUpdate).inMilliseconds;
    if (diff >= 1000) {
      setState(() {
        _fps = _frameCount * 1000 / diff;
        _frameCount = 0;
        _lastFpsUpdate = now;
      });
    }

    // Trigger repaint
    _painterKey.currentContext?.findRenderObject()?.markNeedsPaint();
  }

  void _initializePhysics(BoxConstraints constraints) {
    if (_isInitialized) return; // Prevent double initialization

    _lastConstraints = constraints;
    _physics.setSize(constraints.maxWidth, constraints.maxHeight);
    _physics.initializeBubbles(60, seed: 42); // Fixed seed for initial load

    debugPrint(
        'Initialized ${_physics.bubbles.length} bubbles at center (${constraints.maxWidth / 2}, ${constraints.maxHeight / 2})');

    _isInitialized = true;
    _isRunning = true;

    if (!_ticker.isActive) {
      _ticker.start();
    }

    // Force rebuild after initialization
    if (mounted) {
      setState(() {});
    }
  }

  void _resetAnimation() {
    if (_lastConstraints == null) return;

    // Stop ticker
    if (_ticker.isActive) {
      _ticker.stop();
    }

    // Clear bubbles
    for (final bubble in _physics.bubbles) {
      bubble.dispose();
    }
    _physics.bubbles.clear();

    // Reset state
    _physics.wakeFromSettled();
    _fps = 0;
    _frameCount = 0;
    _lastFpsUpdate = DateTime.now();

    // Reinitialize with new random seed
    _physics.initializeBubbles(60);

    // Restart
    _isRunning = true;
    _ticker.start();

    setState(() {});
    debugPrint('Animation reset with ${_physics.bubbles.length} bubbles');
  }

  void _toggleAnimation() {
    setState(() {
      if (_isRunning) {
        _ticker.stop();
        _isRunning = false;
      } else {
        _ticker.start();
        _isRunning = true;
        _physics.wakeFromSettled();
      }
    });
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1421),
      body: Stack(
        children: [
          // Bubble canvas
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Initialize on first valid constraints
                if (!_isInitialized &&
                    constraints.maxWidth > 0 &&
                    constraints.maxHeight > 0) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _initializePhysics(constraints);
                  });
                }

                // Always show the canvas, even if empty initially
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (d) => _physics.touchPosition = d.localPosition,
                  onPanUpdate: (d) => _physics.touchPosition = d.localPosition,
                  onPanEnd: (_) => _physics.touchPosition = null,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: _painterKey,
                      painter: BubbleChartPainter(
                        bubbles: _physics.bubbles,
                        physics: _physics,
                      ),
                      size: Size.infinite,
                    ),
                  ),
                );
              },
            ),
          ),

          // FPS overlay and controls
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Row(
              children: [
                // FPS counter
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'FPS: ${_fps.toStringAsFixed(1)}',
                    style: TextStyle(
                      color: _fps < 30
                          ? Colors.red
                          : _fps < 55
                              ? Colors.orange
                              : Colors.green,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                // Play/Pause button
                _buildControlButton(
                  icon: _isRunning ? Icons.pause : Icons.play_arrow,
                  onPressed: _toggleAnimation,
                  tooltip: _isRunning ? 'Pause' : 'Play',
                ),
                const SizedBox(width: 8),
                // Reset button
                _buildControlButton(
                  icon: Icons.refresh,
                  onPressed: _resetAnimation,
                  tooltip: 'Reset',
                ),
              ],
            ),
          ),

          // Info text
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Bubble Physics Performance Test\n'
                '60 bubbles with RadialGradient shaders and TextPainters.\n'
                'Touch to interact. Watch FPS on Adreno 840 devices.',
                style: TextStyle(color: Colors.white70, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// BUBBLE MODEL
// ============================================================================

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

// ============================================================================
// PHYSICS ENGINE
// ============================================================================

class BubblePhysics {
  final List<Bubble> bubbles = [];
  Offset? touchPosition;

  double _width = 0;
  double _height = 0;
  double _centerX = 0;
  double _centerY = 0;

  // Physics constants
  static const double friction = 0.90;
  static const double centerPull = 0.001;
  static const double collisionStrength = 0.08;
  static const double mouseRepulsion = 0.9;
  static const double mouseRadius = 200.0;
  static const double wallBounce = 0.35;

  // Settled state tracking
  static const double _settledVelocityThreshold = 0.1;
  static const int _settledFrameCount = 30;
  int _consecutiveSettledFrames = 0;

  /// Whether the animation is fully settled (exposed for debugging)
  bool isFullySettled = false;

  void setSize(double width, double height) {
    if (width <= 0 || height <= 0) return;
    _width = width;
    _height = height;
    _centerX = width / 2;
    _centerY = height / 2;

    for (final bubble in bubbles) {
      bubble.x = bubble.x.clamp(bubble.radius, _width - bubble.radius);
      bubble.y = bubble.y.clamp(bubble.radius, _height - bubble.radius);
    }
  }

  void initializeBubbles(int count, {int? seed}) {
    for (final bubble in bubbles) {
      bubble.dispose();
    }
    bubbles.clear();

    final random = Random(seed ?? DateTime.now().millisecondsSinceEpoch);
    final symbols = [
      'BTC',
      'ETH',
      'SOL',
      'BNB',
      'XRP',
      'ADA',
      'DOGE',
      'AVAX',
      'DOT',
      'LINK',
      'MATIC',
      'UNI',
      'SHIB',
      'LTC',
      'ATOM',
      'TRX',
      'XLM',
      'ETC',
      'FIL',
      'NEAR',
      'APT',
      'OP',
      'ARB',
      'SUI',
      'INJ',
      'SEI',
      'FTM',
      'ALGO',
      'VET',
      'SAND',
    ];

    for (int i = 0; i < count; i++) {
      final performance = (random.nextDouble() * 40) - 20; // -20% to +20%
      final radius = 20.0 + random.nextDouble() * 40; // 20px to 60px
      final symbol = symbols[i % symbols.length];

      bubbles.add(Bubble(
        symbol: symbol,
        performance: performance,
        x: _centerX + (random.nextDouble() * 200 - 100),
        y: _centerY + (random.nextDouble() * 200 - 100),
        radius: radius,
      ));
    }
  }

  void update() {
    _applyCenterGravity();
    _applyCollisions();
    _applyMouseRepulsion();
    _applyFriction();
    _applyWallConstraints();
    _updatePositions();

    for (final bubble in bubbles) {
      if (bubble.vx.abs() < 0.05) bubble.vx = 0;
      if (bubble.vy.abs() < 0.05) bubble.vy = 0;
    }
  }

  void _applyCenterGravity() {
    for (final bubble in bubbles) {
      final dx = _centerX - bubble.x;
      final dy = _centerY - bubble.y;
      bubble.vx += dx * centerPull;
      bubble.vy += dy * centerPull;
    }
  }

  void _applyCollisions() {
    for (int i = 0; i < bubbles.length; i++) {
      for (int j = i + 1; j < bubbles.length; j++) {
        final a = bubbles[i];
        final b = bubbles[j];

        final dx = b.x - a.x;
        final dy = b.y - a.y;
        final distance = sqrt(dx * dx + dy * dy);
        final minDistance = a.radius + b.radius;

        if (distance < minDistance && distance > 0) {
          final nx = dx / distance;
          final ny = dy / distance;
          final overlap = minDistance - distance;
          final force = overlap * collisionStrength;

          a.vx -= nx * force;
          a.vy -= ny * force;
          b.vx += nx * force;
          b.vy += ny * force;
        }
      }
    }
  }

  void _applyMouseRepulsion() {
    final touch = touchPosition;
    if (touch == null) return;

    for (final bubble in bubbles) {
      final dx = bubble.x - touch.dx;
      final dy = bubble.y - touch.dy;
      final distance = sqrt(dx * dx + dy * dy);

      if (distance < mouseRadius && distance > 0) {
        final force = (1 - distance / mouseRadius) * mouseRepulsion;
        bubble.vx += (dx / distance) * force;
        bubble.vy += (dy / distance) * force;
      }
    }
  }

  void _applyFriction() {
    for (final bubble in bubbles) {
      bubble.vx *= friction;
      bubble.vy *= friction;
    }
  }

  void _applyWallConstraints() {
    for (final bubble in bubbles) {
      if (bubble.x - bubble.radius < 0) {
        bubble.x = bubble.radius;
        bubble.vx = bubble.vx.abs() * wallBounce;
      }
      if (bubble.x + bubble.radius > _width) {
        bubble.x = _width - bubble.radius;
        bubble.vx = -bubble.vx.abs() * wallBounce;
      }
      if (bubble.y - bubble.radius < 0) {
        bubble.y = bubble.radius;
        bubble.vy = bubble.vy.abs() * wallBounce;
      }
      if (bubble.y + bubble.radius > _height) {
        bubble.y = _height - bubble.radius;
        bubble.vy = -bubble.vy.abs() * wallBounce;
      }
    }
  }

  void _updatePositions() {
    for (final bubble in bubbles) {
      bubble.updatePosition();
    }
  }

  bool get hasActiveTouch => touchPosition != null;

  bool get needsRepaint {
    if (hasActiveTouch) {
      _consecutiveSettledFrames = 0;
      isFullySettled = false;
      return true;
    }

    final allSettled = bubbles.every((bubble) {
      final speed = sqrt(bubble.vx * bubble.vx + bubble.vy * bubble.vy);
      return speed < _settledVelocityThreshold;
    });

    if (allSettled) {
      _consecutiveSettledFrames++;
      if (_consecutiveSettledFrames >= _settledFrameCount) {
        isFullySettled = true;
        return false;
      }
    } else {
      _consecutiveSettledFrames = 0;
      isFullySettled = false;
    }

    return true;
  }

  void wakeFromSettled() {
    _consecutiveSettledFrames = 0;
    isFullySettled = false;
  }
}

// ============================================================================
// CUSTOM PAINTER
// ============================================================================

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
