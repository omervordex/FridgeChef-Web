import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Brand / empty-state illustrations drawn with CustomPainter (no assets).
enum EmptyIllustrationKind {
  pantry,
  favorites,
  shopping,
  recipes,
  chat,
  plan,
  generic,
}

class EmptyIllustration extends StatelessWidget {
  const EmptyIllustration({
    super.key,
    required this.kind,
    this.size = 140,
  });

  final EmptyIllustrationKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EmptyPainter(kind: kind, scheme: colorScheme),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 96,
    this.onDark = false,
  });

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandPainter(
          primary: onDark ? Colors.white : colorScheme.primary,
          secondary: onDark
              ? Colors.white.withValues(alpha: 0.85)
              : colorScheme.secondary,
          accent: colorScheme.secondary,
        ),
      ),
    );
  }
}

class _BrandPainter extends CustomPainter {
  _BrandPainter({
    required this.primary,
    required this.secondary,
    required this.accent,
  });

  final Color primary;
  final Color secondary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.shortestSide * 0.46;

    final bg = Paint()
      ..shader = RadialGradient(
        colors: [
          primary.withValues(alpha: 0.22),
          primary.withValues(alpha: 0.05),
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    canvas.drawCircle(Offset(cx, cy), r, bg);

    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy + size.height * 0.04),
        width: size.width * 0.55,
        height: size.height * 0.42,
      ),
      Radius.circular(size.width * 0.08),
    );
    canvas.drawRRect(body, Paint()..color = primary);

    final lid = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy - size.height * 0.16),
        width: size.width * 0.62,
        height: size.height * 0.12,
      ),
      Radius.circular(size.width * 0.06),
    );
    canvas.drawRRect(lid, Paint()..color = secondary);

    final handle = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.04
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, cy - size.height * 0.22),
        width: size.width * 0.28,
        height: size.height * 0.18,
      ),
      math.pi,
      math.pi,
      false,
      handle,
    );

    final leaf = Path()
      ..moveTo(cx + size.width * 0.12, cy + size.height * 0.02)
      ..quadraticBezierTo(
        cx + size.width * 0.28,
        cy - size.height * 0.02,
        cx + size.width * 0.22,
        cy + size.height * 0.14,
      )
      ..quadraticBezierTo(
        cx + size.width * 0.14,
        cy + size.height * 0.1,
        cx + size.width * 0.12,
        cy + size.height * 0.02,
      );
    canvas.drawPath(leaf, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _BrandPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.accent != accent;
}

class _EmptyPainter extends CustomPainter {
  _EmptyPainter({required this.kind, required this.scheme});

  final EmptyIllustrationKind kind;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawCircle(
      Offset(cx, cy),
      size.shortestSide * 0.46,
      Paint()..color = scheme.primaryContainer.withValues(alpha: 0.55),
    );

    switch (kind) {
      case EmptyIllustrationKind.pantry:
        _fridge(canvas, size);
      case EmptyIllustrationKind.favorites:
        _heart(canvas, size);
      case EmptyIllustrationKind.shopping:
        _bag(canvas, size);
      case EmptyIllustrationKind.recipes:
        _plate(canvas, size);
      case EmptyIllustrationKind.chat:
        _bubble(canvas, size);
      case EmptyIllustrationKind.plan:
        _calendar(canvas, size);
      case EmptyIllustrationKind.generic:
        _plate(canvas, size);
    }
  }

  void _fridge(Canvas canvas, Size size) {
    final paint = Paint()..color = scheme.primary;
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.52),
        width: size.width * 0.38,
        height: size.height * 0.5,
      ),
      const Radius.circular(10),
    );
    canvas.drawRRect(body, paint);
    canvas.drawLine(
      Offset(size.width * 0.35, size.height * 0.42),
      Offset(size.width * 0.65, size.height * 0.42),
      Paint()
        ..color = scheme.onPrimary.withValues(alpha: 0.5)
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      Offset(size.width * 0.62, size.height * 0.55),
      3,
      Paint()..color = scheme.onPrimary,
    );
  }

  void _heart(Canvas canvas, Size size) {
    final path = Path();
    final cx = size.width / 2;
    final cy = size.height / 2;
    path.moveTo(cx, cy + size.height * 0.18);
    path.cubicTo(
      cx - size.width * 0.28,
      cy + size.height * 0.02,
      cx - size.width * 0.22,
      cy - size.height * 0.18,
      cx,
      cy - size.height * 0.08,
    );
    path.cubicTo(
      cx + size.width * 0.22,
      cy - size.height * 0.18,
      cx + size.width * 0.28,
      cy + size.height * 0.02,
      cx,
      cy + size.height * 0.18,
    );
    canvas.drawPath(path, Paint()..color = scheme.error);
  }

  void _bag(Canvas canvas, Size size) {
    final paint = Paint()..color = scheme.secondary;
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.55),
        width: size.width * 0.4,
        height: size.height * 0.36,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, paint);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.4),
        width: size.width * 0.28,
        height: size.height * 0.22,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = scheme.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  void _plate(Canvas canvas, Size size) {
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.52),
      size.width * 0.22,
      Paint()..color = scheme.primary,
    );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.52),
      size.width * 0.12,
      Paint()..color = scheme.primaryContainer,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.72),
        width: size.width * 0.42,
        height: size.height * 0.06,
      ),
      Paint()..color = scheme.outlineVariant,
    );
  }

  void _bubble(Canvas canvas, Size size) {
    final bubble = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.48, size.height * 0.48),
        width: size.width * 0.48,
        height: size.height * 0.32,
      ),
      const Radius.circular(18),
    );
    canvas.drawRRect(bubble, Paint()..color = scheme.primary);
    final tail = Path()
      ..moveTo(size.width * 0.32, size.height * 0.6)
      ..lineTo(size.width * 0.28, size.height * 0.72)
      ..lineTo(size.width * 0.42, size.height * 0.62)
      ..close();
    canvas.drawPath(tail, Paint()..color = scheme.primary);
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(size.width * (0.38 + i * 0.1), size.height * 0.48),
        4,
        Paint()..color = scheme.onPrimary,
      );
    }
  }

  void _calendar(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.52),
        width: size.width * 0.42,
        height: size.height * 0.4,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(body, Paint()..color = scheme.tertiary);
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.29,
        size.height * 0.34,
        size.width * 0.42,
        size.height * 0.1,
      ),
      Paint()..color = scheme.primary,
    );
  }

  @override
  bool shouldRepaint(covariant _EmptyPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.scheme != scheme;
}
