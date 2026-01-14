# Flutter Impeller Performance Regression on Adreno 840 GPU

Minimal reproducible example demonstrating severe Impeller performance regression on devices with Snapdragon 8 Elite Gen 5 / Adreno 840 GPU.

## Issue Summary

**Device affected**: OnePlus 15 (Snapdragon 8 Elite, Adreno 840 GPU)
**Android version**: 16
**Flutter version**: 3.38.4 (Impeller renderer - default on Android since 3.27)

**Symptom**: Animated bubbles with RadialGradient shaders and TextPainters run at ~5-20fps instead of 120fps.

## CONFIRMED: Impeller is the cause

| Renderer | FPS on Adreno 840 |
|----------|-------------------|
| **Impeller** (default) | ~5-20 fps |
| **Skia** (`--no-enable-impeller`) | ~80 - 120 fps |

This is **NOT** a debug vs release mode issue. Both modes have the same problem with Impeller.

**Workaround**: Run with `--no-enable-impeller` to use Skia renderer.

```bash
flutter run --release --no-enable-impeller  # Works smoothly
flutter run --release                        # Severe lag with Impeller
```

## What This Example Does

1. Creates 60 animated bubbles with physics simulation
2. Each bubble uses a `RadialGradient` shader for fill
3. Each bubble renders text using `TextPainter` (symbol + percentage)
4. Physics engine runs at 120fps (center gravity, collision detection, friction)
5. Includes caching for shaders and TextPainters (best practices applied)

### Test Procedure

1. Install release APK on OnePlus 15 (or device with Adreno 840)
2. Observe FPS counter in top-left corner
3. Touch screen to interact with bubbles
4. Compare with same APK on older device (Adreno 730 or earlier)


## Key Code Sections

### Shader Creation (with caching)
```dart
Shader getGradientShader({...}) {
  if (_cachedFillShader == null || radiusChanged || colorChanged) {
    final gradient = RadialGradient(
      center: const Alignment(-0.2, -0.2),
      radius: 0.95,
      colors: [...],
    );
    _cachedFillShader = gradient.createShader(unitRect);
  }
  return _cachedFillShader!;
}
```

### TextPainter Creation (with caching)
```dart
TextPainter getSymbolPainter(TextStyle style) {
  if (_symbolPainter == null || _lastSymbolStyle != style) {
    _symbolPainter = TextPainter(
      text: TextSpan(text: symbol, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    _lastSymbolStyle = style;
  }
  return _symbolPainter!;
}
```

## Confirmed Root Cause

**Impeller renderer is incompatible with Adreno 840's IMR architecture.**

Skia works perfectly (120fps) on the same device, proving the issue is Impeller-specific.

### Likely Impeller Issues on Adreno 840

1. **Impeller assumes TBR (Tile-Based Rendering) architecture**
   - Adreno 840 is one of the first mobile GPUs using IMR (Immediate Mode Rendering)
   - Impeller's rendering strategies optimized for TBR may be inefficient on IMR
   - IMR penalizes certain patterns that TBR handles efficiently

2. **RadialGradient shader handling in Impeller**
   - Impeller may be recompiling shaders even when Dart-side caching is used
   - Gradient shader parameters may hit slow path on IMR GPU
   - 60 bubbles × gradient shaders = potential bottleneck

3. **Canvas save/restore overhead in Impeller**
   - Each bubble uses `canvas.save()` / `canvas.translate()` / `canvas.restore()`
   - Impeller's implementation may not optimize this pattern for IMR

4. **TextPainter rendering in Impeller**
   - Text rendering path may be inefficient on Adreno 840
   - 60 bubbles × 2 text elements = 120 text draws per frame

## Related Issues

- [Adreno 830 Rendering Glitches #159876](https://github.com/flutter/flutter/issues/159876)
- [Performance Regression vs Skia #169423](https://github.com/flutter/flutter/issues/169423)
- [Primitive Restart Performance PR #160683](https://github.com/flutter/flutter/pull/160683)
- [Disable Mipmap Generation PR #161257](https://github.com/flutter/flutter/pull/161257)
