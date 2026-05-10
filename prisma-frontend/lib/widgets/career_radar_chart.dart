import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/growth_insight.dart';
import '../theme/app_theme.dart';

class CareerRadarChart extends StatelessWidget {
  const CareerRadarChart({
    super.key,
    required this.points,
  });

  final List<SkillRadarPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        SizedBox(
          height: 240,
          child: CustomPaint(
            painter: _CareerRadarPainter(points),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: const [
            _LegendChip(
              color: AppTheme.primaryColor,
              label: 'Your CV',
            ),
            _LegendChip(
              color: AppTheme.secondaryColor,
              label: 'Market target',
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _CareerRadarPainter extends CustomPainter {
  _CareerRadarPainter(this.points);

  final List<SkillRadarPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 8);
    final radius = math.min(size.width, size.height) * 0.31;
    final angleStep = (math.pi * 2) / points.length;
    final labelRadius = radius + 28;

    final gridPaint = Paint()
      ..color = Colors.grey.shade300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var step = 1; step <= 4; step++) {
      final scale = step / 4;
      final path = Path();
      for (var i = 0; i < points.length; i++) {
        final angle = -math.pi / 2 + angleStep * i;
        final point = Offset(
          center.dx + math.cos(angle) * radius * scale,
          center.dy + math.sin(angle) * radius * scale,
        );
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    for (var i = 0; i < points.length; i++) {
      final angle = -math.pi / 2 + angleStep * i;
      final end = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawLine(center, end, gridPaint);

      final labelOffset = Offset(
        center.dx + math.cos(angle) * labelRadius,
        center.dy + math.sin(angle) * labelRadius,
      );
      _drawLabel(canvas, labelOffset, points[i].label);
    }

    _drawPolygon(
      canvas,
      center,
      radius,
      angleStep,
      points.map((point) => point.marketScore).toList(),
      AppTheme.secondaryColor.withValues(alpha: 0.18),
      AppTheme.secondaryColor,
    );
    _drawPolygon(
      canvas,
      center,
      radius,
      angleStep,
      points.map((point) => point.userScore).toList(),
      AppTheme.primaryColor.withValues(alpha: 0.20),
      AppTheme.primaryColor,
    );
  }

  void _drawPolygon(
    Canvas canvas,
    Offset center,
    double radius,
    double angleStep,
    List<double> values,
    Color fillColor,
    Color strokeColor,
  ) {
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final angle = -math.pi / 2 + angleStep * i;
      final scaledRadius = radius * (values[i].clamp(0, 100) / 100);
      final point = Offset(
        center.dx + math.cos(angle) * scaledRadius,
        center.dy + math.sin(angle) * scaledRadius,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    for (var i = 0; i < values.length; i++) {
      final angle = -math.pi / 2 + angleStep * i;
      final scaledRadius = radius * (values[i].clamp(0, 100) / 100);
      final point = Offset(
        center.dx + math.cos(angle) * scaledRadius,
        center.dy + math.sin(angle) * scaledRadius,
      );
      canvas.drawCircle(
        point,
        3.5,
        Paint()..color = strokeColor,
      );
    }
  }

  void _drawLabel(Canvas canvas, Offset center, String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.textSecondary,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 2,
    )..layout(maxWidth: 70);

    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _CareerRadarPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}
