import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'bubble_physics.dart';
import 'bubble_chart_painter.dart';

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
    if (_isInitialized) return;

    _lastConstraints = constraints;
    _physics.setSize(constraints.maxWidth, constraints.maxHeight);
    _physics.initializeBubbles(60, seed: 42);

    debugPrint(
        'Initialized ${_physics.bubbles.length} bubbles at center (${constraints.maxWidth / 2}, ${constraints.maxHeight / 2})');

    _isInitialized = true;
    _isRunning = true;

    if (!_ticker.isActive) {
      _ticker.start();
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _resetAnimation() {
    if (_lastConstraints == null) return;

    if (_ticker.isActive) {
      _ticker.stop();
    }

    for (final bubble in _physics.bubbles) {
      bubble.dispose();
    }
    _physics.bubbles.clear();

    _physics.wakeFromSettled();
    _fps = 0;
    _frameCount = 0;
    _lastFpsUpdate = DateTime.now();

    _physics.initializeBubbles(60);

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
                if (!_isInitialized &&
                    constraints.maxWidth > 0 &&
                    constraints.maxHeight > 0) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _initializePhysics(constraints);
                  });
                }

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
                _buildControlButton(
                  icon: _isRunning ? Icons.pause : Icons.play_arrow,
                  onPressed: _toggleAnimation,
                  tooltip: _isRunning ? 'Pause' : 'Play',
                ),
                const SizedBox(width: 8),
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
