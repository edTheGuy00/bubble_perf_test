import 'dart:math';
import 'package:flutter/material.dart';
import 'bubble.dart';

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
      'BTC', 'ETH', 'SOL', 'BNB', 'XRP', 'ADA', 'DOGE', 'AVAX', 'DOT', 'LINK',
      'MATIC', 'UNI', 'SHIB', 'LTC', 'ATOM', 'TRX', 'XLM', 'ETC', 'FIL', 'NEAR',
      'APT', 'OP', 'ARB', 'SUI', 'INJ', 'SEI', 'FTM', 'ALGO', 'VET', 'SAND',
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
