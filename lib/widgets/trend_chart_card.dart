import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/currency_type.dart';

class TrendChartCard extends StatelessWidget {
  const TrendChartCard({
    super.key,
    required this.result,
  });

  final InflationResult result;

  @override
  Widget build(BuildContext context) {
    final points = result.trendPoints;
    if (points.length < 2) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasWageSeries = points.any((p) => p.wageIndex != null);

    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  'Growth index (${points.first.year} = 100)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LegendDot(color: colors.primary, label: 'Prices (CPI)'),
                    if (hasWageSeries) ...[
                      const SizedBox(width: 12),
                      _LegendDot(color: colors.tertiary, label: 'Avg Salary'),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            RepaintBoundary(
              child: SizedBox(
                height: 132,
                width: double.infinity,
                child: CustomPaint(
                  painter: _TrendPainter(
                    points: points,
                    cpiColor: colors.primary,
                    wageColor: colors.tertiary,
                    gridColor: colors.outlineVariant,
                    labelColor: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${points.first.year}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  '${points.last.year}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.points,
    required this.cpiColor,
    required this.wageColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<TrendPoint> points;
  final Color cpiColor;
  final Color wageColor;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width <= 0 || size.height <= 0) return;

    double minVal = double.infinity;
    double maxVal = double.negativeInfinity;
    for (final p in points) {
      minVal = math.min(minVal, p.cpiIndex);
      maxVal = math.max(maxVal, p.cpiIndex);
      if (p.wageIndex != null) {
        minVal = math.min(minVal, p.wageIndex!);
        maxVal = math.max(maxVal, p.wageIndex!);
      }
    }
    if ((maxVal - minVal).abs() < 1e-6) {
      minVal -= 10;
      maxVal += 10;
    }

    const topPad = 8.0;
    const bottomPad = 6.0;
    final chartHeight = size.height - topPad - bottomPad;

    double xFor(int i) => (i / (points.length - 1)) * size.width;
    double yFor(double val) {
      final norm = (val - minVal) / (maxVal - minVal);
      return topPad + chartHeight * (1.0 - norm);
    }

    // Subtle horizontal gridlines
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.0;
    for (int i = 0; i <= 2; i++) {
      final y = topPad + (chartHeight * i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // CPI path + subtle fill
    final cpiPath = Path();
    final fillPath = Path();
    for (int i = 0; i < points.length; i++) {
      final x = xFor(i);
      final y = yFor(points[i].cpiIndex);
      if (i == 0) {
        cpiPath.moveTo(x, y);
        fillPath.moveTo(x, topPad + chartHeight);
        fillPath.lineTo(x, y);
      } else {
        cpiPath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, topPad + chartHeight);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..color = cpiColor.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      cpiPath,
      Paint()
        ..color = cpiColor
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    // Wage path (when available)
    final wagePath = Path();
    bool started = false;
    for (int i = 0; i < points.length; i++) {
      final w = points[i].wageIndex;
      if (w == null) {
        started = false;
        continue;
      }
      final x = xFor(i);
      final y = yFor(w);
      if (!started) {
        wagePath.moveTo(x, y);
        started = true;
      } else {
        wagePath.lineTo(x, y);
      }
    }
    if (started) {
      canvas.drawPath(
        wagePath,
        Paint()
          ..color = wageColor
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.cpiColor != cpiColor ||
        oldDelegate.wageColor != wageColor;
  }
}
