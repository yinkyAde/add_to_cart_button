import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(textTheme: GoogleFonts.vt323TextTheme()),
      home: const Scaffold(
        backgroundColor: Color(0xFFEFEFF1),
        body: Center(child: FinalLookDemo()),
      ),
    );
  }
}

class FinalLookDemo extends StatelessWidget {
  const FinalLookDemo({super.key});
  @override
  Widget build(BuildContext context) {
    const double w = 460;
    const double h = 150;
    return RainbowGlassButton(
      width: w,
      height: h,
      cornerRadius: h * 0.22,
      gap: h * 0.10,
      label: '+ Add to cart',
    );
  }
}

class RainbowGlassButton extends StatefulWidget {
  const RainbowGlassButton({
    super.key,
    required this.width,
    required this.height,
    required this.label,
    this.cornerRadius = 22,
    this.gap = 16,
  });
  final double width;
  final double height;
  final String label;
  final double cornerRadius;
  final double gap;

  @override
  State<RainbowGlassButton> createState() => _RainbowGlassButtonState();
}

class _RainbowGlassButtonState extends State<RainbowGlassButton>
    with TickerProviderStateMixin {
  late final AnimationController _rotCtrl;
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _rotCtrl.dispose();
    _pressCtrl.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (pressed) {
      _pressCtrl.forward();
    } else {
      _pressCtrl.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rrGlass  = BorderRadius.circular(widget.cornerRadius * 1.30);
    final rrButton = BorderRadius.circular(widget.cornerRadius * 0.85);
    final glassSize =
    Size(widget.width + widget.gap * 2, widget.height + widget.gap * 2);

    final dpr = MediaQuery.of(context).devicePixelRatio;

    return AnimatedBuilder(
      animation: Listenable.merge([_rotCtrl, _pressCtrl]),
      builder: (context, _) {
        final rotation = _rotCtrl.value * 2 * math.pi;
        final pressT   = Curves.easeOutCubic.transform(_pressCtrl.value);

        final double scale = lerpDouble(1.0, 0.965, pressT)!;

        // Hide the big rainbow while pressed so only the thin outline remains.
        final bandOpacity = pressT < 0.05 ? 0.80 * (1.0 - pressT * 20.0) : 0.0;

        return SizedBox(
          width: glassSize.width + 48,
          height: glassSize.height + 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _HaloFill(size: glassSize, borderRadius: rrGlass),

              Opacity(
                opacity: bandOpacity,
                child: _RotatingRainbowBand(
                  size: Size(glassSize.width + 8, glassSize.height + 8),
                  borderRadius: rrGlass,
                  rotation: rotation,
                ),
              ),

              // Glass with inner cutout for the button.
              SizedBox(
                width: glassSize.width,
                height: glassSize.height,
                child: ClipPath(
                  clipper: _GlassRingClipper(
                    outerRadius: rrGlass,
                    innerSize: Size(widget.width, widget.height),
                    innerRadius: rrButton,
                    cutoutInset: 2.0,
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: rrGlass,
                        color: Colors.white.withAlpha((0.18 * 255).toInt()),
                        border: Border.all(
                          color: Colors.white.withAlpha((0.38 * 255).toInt()),
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Button shadow behind
              IgnorePointer(
                child: SizedBox(
                  width: widget.width,
                  height: widget.height,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: rrButton,
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 30,
                          offset: Offset(0, 14),
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Luminous, soft, hairline outline that hugs the *scaled* button.
              _PressedOutlineRing(
                canvasSize: Size(glassSize.width, glassSize.height),
                buttonSize: Size(widget.width, widget.height),
                radius: rrButton,
                rotation: rotation,
                opacity: pressT,
                devicePixelRatio: dpr,
                scale: scale,
              ),

              // Foreground button (scales on press)
              _ConcavePillButton(
                size: Size(widget.width, widget.height),
                borderRadius: rrButton,
                label: widget.label,
                rotation: rotation,
                pressT: pressT,
                onPressedChange: _setPressed,
                onTap: () {},
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Returns a ring path (outer RRect minus inner button cutout).
class _GlassRingClipper extends CustomClipper<Path> {
  _GlassRingClipper({
    required this.outerRadius,
    required this.innerSize,
    required this.innerRadius,
    this.cutoutInset = 0,
  });

  final BorderRadius outerRadius;
  final Size innerSize;
  final BorderRadius innerRadius;
  final double cutoutInset;

  @override
  Path getClip(Size size) {
    final or = outerRadius.resolve(TextDirection.ltr);
    final outer = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: or.topLeft, topRight: or.topRight,
      bottomLeft: or.bottomLeft, bottomRight: or.bottomRight,
    );

    final innerLeft = (size.width - innerSize.width) / 2 - cutoutInset;
    final innerTop  = (size.height - innerSize.height) / 2 - cutoutInset;
    final innerRect = Rect.fromLTWH(
      innerLeft, innerTop,
      innerSize.width  + cutoutInset * 2,
      innerSize.height + cutoutInset * 2,
    );

    final ir = innerRadius.resolve(TextDirection.ltr);
    final inner = RRect.fromRectAndCorners(
      innerRect,
      topLeft: Radius.circular(ir.topLeft.x + cutoutInset),
      topRight: Radius.circular(ir.topRight.x + cutoutInset),
      bottomLeft: Radius.circular(ir.bottomLeft.x + cutoutInset),
      bottomRight: Radius.circular(ir.bottomRight.x + cutoutInset),
    );

    final pOuter = Path()..addRRect(outer);
    final pInner = Path()..addRRect(inner);
    return Path.combine(PathOperation.difference, pOuter, pInner);
  }

  @override
  bool shouldReclip(covariant _GlassRingClipper old) =>
      old.outerRadius != outerRadius ||
          old.innerSize != innerSize ||
          old.innerRadius != innerRadius ||
          old.cutoutInset != cutoutInset;
}

// ===== Background bits =====

class _HaloFill extends StatelessWidget {
  const _HaloFill({required this.size, required this.borderRadius});
  final Size size;
  final BorderRadius borderRadius;
  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
      child: Container(
        width: size.width,
        height: size.height,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0x88BDC6FF),
              Color(0x88FF8DB5),
              Color(0x88FFE08A),
              Color(0x88A5F3B3),
              Color(0x889FD5FF),
              Color(0x88BDC6FF),
            ],
          ),
        ),
      ),
    );
  }
}

class _RotatingRainbowBand extends StatelessWidget {
  const _RotatingRainbowBand({
    required this.size,
    required this.borderRadius,
    required this.rotation,
  });
  final Size size;
  final BorderRadius borderRadius;
  final double rotation;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _EdgeMaskedRainbowPainter(
        borderRadius: borderRadius,
        rotation: rotation,
      ),
    );
  }
}

class _EdgeMaskedRainbowPainter extends CustomPainter {
  _EdgeMaskedRainbowPainter({required this.borderRadius, required this.rotation});
  final BorderRadius borderRadius;
  final double rotation;

  static const double bandWidth = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final outer = RRect.fromRectAndCorners(
      rect.deflate(6),
      topLeft: borderRadius.topLeft,
      topRight: borderRadius.topRight,
      bottomLeft: borderRadius.bottomLeft,
      bottomRight: borderRadius.bottomRight,
    );
    final inner = outer.deflate(bandWidth);

    final ringBand = Path.combine(
      PathOperation.difference,
      Path()..addRRect(outer),
      Path()..addRRect(inner),
    );

    final shader = SweepGradient(
      colors: const [
        Color(0x88FF5A79), Color(0x88FFA34D), Color(0x88FFE06B),
        Color(0x8868F58A), Color(0x8859A5FF), Color(0x88B18CFF),
        Color(0x88FF5A79),
      ],
      stops: const [0.0, 1/6, 2/6, 3/6, 4/6, 5/6, 1.0],
      center: Alignment.center,
      transform: GradientRotation(rotation),
    ).createShader(rect);

    canvas.drawPath(
      ringBand,
      Paint()
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12)
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(covariant _EdgeMaskedRainbowPainter old) =>
      old.rotation != rotation || old.borderRadius != borderRadius;
}

// ===== Foreground button & pressed outline =====

class _ConcavePillButton extends StatefulWidget {
  const _ConcavePillButton({
    required this.size,
    required this.borderRadius,
    required this.label,
    required this.rotation,
    required this.pressT,
    required this.onPressedChange,
    required this.onTap,
  });

  final Size size;
  final BorderRadius borderRadius;
  final String label;
  final double rotation;
  final double pressT;
  final void Function(bool pressed) onPressedChange;
  final VoidCallback onTap;

  @override
  State<_ConcavePillButton> createState() => _ConcavePillButtonState();
}

class _ConcavePillButtonState extends State<_ConcavePillButton> {
  void _down(TapDownDetails _) => widget.onPressedChange(true);
  void _up([TapUpDetails? _]) => widget.onPressedChange(false);
  void _cancel() => widget.onPressedChange(false);

  @override
  Widget build(BuildContext context) {
    final r = widget.borderRadius;
    final size = widget.size;

    final scale = lerpDouble(1.0, 0.965, widget.pressT)!; // subtle press
    final double fontSize = size.height * 0.32;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: _down,
        onTapUp: (d) {
          _up(d);
          widget.onTap();
        },
        onTapCancel: _cancel,
        child: ClipRRect(
          borderRadius: r,
          clipBehavior: Clip.hardEdge,
          child: Transform.scale(
            scale: scale,
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(painter: _ButtonBackgroundPainter(r)),
                  const CustomPaint(painter: _ConcavePillPainter()),
                  Center(
                    child: Text(
                      widget.label,
                      style: GoogleFonts.vt323(
                        color: Colors.white,
                        fontSize: fontSize,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Ultra-thin rainbow border hugging the *scaled* button edge.
class _PressedOutlineRing extends StatelessWidget {
  const _PressedOutlineRing({
    required this.canvasSize,
    required this.buttonSize,
    required this.radius,
    required this.rotation,
    required this.opacity,
    required this.devicePixelRatio,
    required this.scale,
  });

  final Size canvasSize;
  final Size buttonSize;
  final BorderRadius radius;
  final double rotation;
  final double opacity;
  final double devicePixelRatio;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: CustomPaint(
          size: canvasSize,
          painter: _PressedOutlineRingPainter(
            buttonSize: buttonSize,
            radius: radius,
            rotation: rotation,
            devicePixelRatio: devicePixelRatio,
            scale: scale,
          ),
        ),
      ),
    );
  }
}

class _PressedOutlineRingPainter extends CustomPainter {
  _PressedOutlineRingPainter({
    required this.buttonSize,
    required this.radius,
    required this.rotation,
    required this.devicePixelRatio,
    required this.scale,
  });

  final Size buttonSize;
  final BorderRadius radius;
  final double rotation;
  final double devicePixelRatio;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Scaled button geometry.
    final innerRect = Rect.fromCenter(
      center: center,
      width: buttonSize.width * scale,
      height: buttonSize.height * scale,
    );

    final br = radius.resolve(TextDirection.ltr);
    final inner = RRect.fromRectAndCorners(
      innerRect,
      topLeft: Radius.circular(br.topLeft.x * scale),
      topRight: Radius.circular(br.topRight.x * scale),
      bottomLeft: Radius.circular(br.bottomLeft.x * scale),
      bottomRight: Radius.circular(br.bottomRight.x * scale),
    );

    // ---- Luminous hairline (~1.5 physical px) with soft edge ----
    const double borderPx = 1.5; // physical pixels
    final double coreStroke =
        (borderPx / devicePixelRatio) - (0.15 / devicePixelRatio);

    // Draw strokes centered just outside the edge.
    final RRect rrect = inner.inflate(coreStroke / 2);

    final Rect shaderBox = rrect.outerRect.inflate(40);

    final Shader baseShader = SweepGradient(
      colors: const [
        Color(0xCCFF5A79), Color(0xCCFFA34D), Color(0xCCFFE06B),
        Color(0xCC68F58A), Color(0xCC59A5FF), Color(0xCCB18CFF),
        Color(0xCCFF5A79),
      ],
      stops: const [0.0, 1/6, 2/6, 3/6, 4/6, 5/6, 1.0],
      center: Alignment.center,
      transform: GradientRotation(rotation),
    ).createShader(shaderBox);

    final Shader glowShader = SweepGradient(
      colors: const [
        Color(0x2AFF5A79), Color(0x2AFFA34D), Color(0x2AFFE06B),
        Color(0x2A68F58A), Color(0x2A59A5FF), Color(0x2AB18CFF),
        Color(0x2AFF5A79),
      ],
      stops: const [0.0, 1/6, 2/6, 3/6, 4/6, 5/6, 1.0],
      center: Alignment.center,
      transform: GradientRotation(rotation),
    ).createShader(shaderBox);

    // Outer additive glows (very soft).
    final List<double> glowStrokes = [
      3.5 / devicePixelRatio,
      7.0 / devicePixelRatio,
      12.0 / devicePixelRatio,
    ];
    for (final sw in glowStrokes) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true
        ..blendMode = BlendMode.plus
        ..shader = glowShader
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, sw * 0.9);
      canvas.drawRRect(rrect.inflate(sw * 0.10), glowPaint);
    }

    // Tight halo to soften the edge of the line itself.
    final double tightHaloWidth = 1.2 / devicePixelRatio;
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tightHaloWidth
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true
      ..blendMode = BlendMode.plus
      ..shader = glowShader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0);
    canvas.drawRRect(rrect, haloPaint);

    // Core luminous line (slight blur so it’s not harsh).
    const double coreBlurSigma = 0.9;
    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = coreStroke
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true
      ..shader = baseShader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, coreBlurSigma);
    canvas.drawRRect(rrect, corePaint);
  }

  @override
  bool shouldRepaint(covariant _PressedOutlineRingPainter old) =>
      old.buttonSize != buttonSize ||
          old.radius != radius ||
          old.rotation != rotation ||
          old.devicePixelRatio != devicePixelRatio ||
          old.scale != scale;
}

// --- Button background & concave pill ---

class _ButtonBackgroundPainter extends CustomPainter {
  _ButtonBackgroundPainter(this.radius);
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final r = radius.resolve(TextDirection.ltr);
    final rect = Offset.zero & size;

    final rr = RRect.fromRectAndCorners(
      rect,
      topLeft: r.topLeft, topRight: r.topRight,
      bottomLeft: r.bottomLeft, bottomRight: r.bottomRight,
    );

    canvas.drawRRect(rr, Paint()..color = const Color(0xFF232323));

    final rrInset = rr.deflate(0.6);
    final gradPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF353535), Color(0xFF232323)],
      ).createShader(rrInset.outerRect);
    canvas.drawRRect(rrInset, gradPaint);
  }

  @override
  bool shouldRepaint(covariant _ButtonBackgroundPainter old) =>
      old.radius != radius;
}

class _ConcavePillPainter extends CustomPainter {
  const _ConcavePillPainter();

  static const double _w = .87;
  static const double _h = .70;
  static const double _dy = 0.0;
  static const double _rx = .40;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect pill = RRect.fromRectXY(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2 + _dy),
        width: size.width * _w,
        height: size.height * _h,
      ),
      size.height * _rx,
      size.height * _rx,
    );

    final Rect pillRect = pill.outerRect;
    final double rad = pillRect.height / 2;

    canvas.save();
    canvas.clipRRect(pill);

    canvas.drawRRect(pill, Paint()..color = const Color(0x11000000));

    final topRect = Rect.fromLTWH(
        pillRect.left, pillRect.top, pillRect.width, pillRect.height * .54);
    canvas.drawRect(
      topRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x22FFFFFF), Color(0x0AFFFFFF), Colors.transparent],
          stops: [0.0, 0.30, 0.60],
        ).createShader(topRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    final botRect = Rect.fromLTWH(
        pillRect.left, pillRect.center.dy, pillRect.width, pillRect.height * .54);
    canvas.drawRect(
      botRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0x33000000), Color(0x12000000), Colors.transparent],
          stops: [0.0, 0.34, 0.78],
        ).createShader(botRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    vignettePaint(Offset c) => Paint()
      ..shader = const RadialGradient(
        center: Alignment.center, radius: 1.0,
        colors: [Color(0x26000000), Color(0x00000000)],
        stops: [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: rad * 1.10))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    canvas.drawRect(
      Rect.fromCircle(center: Offset(pillRect.left + rad, pillRect.center.dy), radius: rad * 1.10),
      vignettePaint(Offset(pillRect.left + rad, pillRect.center.dy)),
    );
    canvas.drawRect(
      Rect.fromCircle(center: Offset(pillRect.right - rad, pillRect.center.dy), radius: rad * 1.10),
      vignettePaint(Offset(pillRect.right - rad, pillRect.center.dy)),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
