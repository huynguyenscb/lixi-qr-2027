import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/tet_template.dart';

/// Vẽ nền template Tết Đinh Mùi 2027:
/// - 8 mẫu cơ bản dùng vector/gradient (100% offline, sắc nét).
/// - 30 mẫu VIP dùng ảnh minh họa độ phân giải cao (tỷ lệ 9:16).
class TemplateBackground extends StatelessWidget {
  const TemplateBackground({super.key, required this.template});

  final TetTemplate template;

  @override
  Widget build(BuildContext context) {
    if (template.isIllustrated) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [template.primaryColor, template.secondaryColor],
          ),
        ),
        child: Image.asset(
          template.imageAsset!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => CustomPaint(
            painter: _TetPatternPainter(template: template),
            size: Size.infinite,
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [template.primaryColor, template.secondaryColor],
        ),
      ),
      child: CustomPaint(
        painter: _TetPatternPainter(template: template),
        size: Size.infinite,
      ),
    );
  }
}

class _TetPatternPainter extends CustomPainter {
  _TetPatternPainter({required this.template});

  final TetTemplate template;

  @override
  void paint(Canvas canvas, Size size) {
    // Khung viền hoàng kim thanh lịch
    final borderPaint = Paint()
      ..color = template.accentColor.withValues(alpha: 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final innerBorderPaint = Paint()
      ..color = template.accentColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(12, 12, size.width - 24, size.height - 24),
        const Radius.circular(18),
      ),
      borderPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(18, 18, size.width - 36, size.height - 36),
        const Radius.circular(14),
      ),
      innerBorderPaint,
    );

    // Góc họa tiết nhỏ
    final cornerPaint = Paint()
      ..color = template.accentColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    for (final corner in [
      const Offset(24, 24),
      Offset(size.width - 24, 24),
      Offset(24, size.height - 24),
      Offset(size.width - 24, size.height - 24),
    ]) {
      canvas.drawCircle(corner, 3.5, cornerPaint);
    }

    switch (template.patternStyle) {
      case TetPatternStyle.royalGold:
        _drawRoyalCircles(canvas, size);
      case TetPatternStyle.maiBlossom:
        _drawBlossoms(canvas, size, const Color(0xFFFFD54F));
      case TetPatternStyle.daoBlossom:
        _drawBlossoms(canvas, size, const Color(0xFFF8BBD0));
      case TetPatternStyle.lanterns:
        _drawGlowDots(canvas, size);
      case TetPatternStyle.fireworks:
        _drawFireworkBursts(canvas, size);
      case TetPatternStyle.minimalist:
      case TetPatternStyle.artwork:
        _drawMinimalAccents(canvas, size);
    }
  }

  void _drawRoyalCircles(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..color = template.accentColor.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (final radius in [60.0, 100.0, 145.0]) {
      canvas.drawCircle(Offset(size.width / 2, size.height * 0.45), radius, ringPaint);
    }
    canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.85), 85, ringPaint);
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.18), 75, ringPaint);
  }

  void _drawBlossoms(Canvas canvas, Size size, Color color) {
    final petalPaint = Paint()..color = color.withValues(alpha: 0.22);
    final centerPaint = Paint()..color = template.accentColor.withValues(alpha: 0.35);
    final points = [
      Offset(size.width * 0.1, size.height * 0.14),
      Offset(size.width * 0.86, size.height * 0.12),
      Offset(size.width * 0.22, size.height * 0.28),
      Offset(size.width * 0.9, size.height * 0.34),
      Offset(size.width * 0.12, size.height * 0.72),
      Offset(size.width * 0.84, size.height * 0.8),
      Offset(size.width * 0.26, size.height * 0.9),
      Offset(size.width * 0.72, size.height * 0.92),
    ];

    for (final c in points) {
      for (int i = 0; i < 5; i++) {
        final angle = (math.pi * 2 / 5) * i - math.pi / 2;
        final p = Offset(c.dx + math.cos(angle) * 10, c.dy + math.sin(angle) * 10);
        canvas.drawCircle(p, 7.5, petalPaint);
      }
      canvas.drawCircle(c, 4, centerPaint);
    }
  }

  void _drawGlowDots(Canvas canvas, Size size) {
    final glow = Paint()..color = template.accentColor.withValues(alpha: 0.16);
    for (int i = 0; i < 16; i++) {
      final dx = (i * 73.0) % size.width;
      final dy = (i * 119.0) % size.height;
      canvas.drawCircle(Offset(dx, dy), 3.0 + (i % 3) * 2.0, glow);
    }
  }

  void _drawFireworkBursts(Canvas canvas, Size size) {
    final rayPaint = Paint()
      ..color = template.accentColor.withValues(alpha: 0.28)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    for (final center in [
      Offset(size.width * 0.2, size.height * 0.16),
      Offset(size.width * 0.82, size.height * 0.22),
      Offset(size.width * 0.16, size.height * 0.82),
      Offset(size.width * 0.85, size.height * 0.86),
    ]) {
      for (int i = 0; i < 12; i++) {
        final angle = (math.pi * 2 / 12) * i;
        final inner = Offset(center.dx + math.cos(angle) * 8, center.dy + math.sin(angle) * 8);
        final outer = Offset(center.dx + math.cos(angle) * 32, center.dy + math.sin(angle) * 32);
        canvas.drawLine(inner, outer, rayPaint);
      }
    }
  }

  void _drawMinimalAccents(Canvas canvas, Size size) {
    final softCircle = Paint()..color = template.accentColor.withValues(alpha: 0.08);
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.12), 110, softCircle);
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.96), 130, softCircle);
  }

  @override
  bool shouldRepaint(covariant _TetPatternPainter oldDelegate) =>
      oldDelegate.template.id != template.id;
}
