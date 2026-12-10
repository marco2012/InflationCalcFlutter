import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/currency_type.dart';
import '../utils/formatters.dart';

class TrendChartCard extends StatefulWidget {
  const TrendChartCard({
    super.key,
    required this.result,
  });

  final InflationResult result;

  @override
  State<TrendChartCard> createState() => _TrendChartCardState();
}

class _TrendChartCardState extends State<TrendChartCard> {
  static const Color _cpiColor = Color(0xFF0E5A43);
  static const Color _cpiColorDark = Color(0xFF34D399);
  static const Color _wageColor = Color(0xFFC99A2E);

  int? _activeIndex;

  void _updateIndexFromDx(double dx, double width) {
    final points = widget.result.trendPoints;
    if (points.length < 2 || width <= 0) return;
    final ratio = (dx / width).clamp(0.0, 1.0);
    final idx = (ratio * (points.length - 1)).round();
    if (_activeIndex != idx) {
      HapticFeedback.selectionClick();
      setState(() => _activeIndex = idx);
    }
  }

  void _clearActive() {
    if (_activeIndex != null) {
      setState(() => _activeIndex = null);
    }
  }

  String _formatPointPrice(double indexValue) {
    final amount = widget.result.originalAmount;
    final scaled = amount * (indexValue / 100.0);
    return AppFormatters.money(scaled, widget.result.endSymbol);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.result.trendPoints;
    if (points.length < 2) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = theme.colorScheme.onSurfaceVariant;
    final cpiLine = isDark ? _cpiColorDark : _cpiColor;
    final hasWageSeries = points.any((p) => p.wageIndex != null);

    final activePoint =
        (_activeIndex != null && _activeIndex! < points.length)
            ? points[_activeIndex!]
            : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  activePoint != null
                      ? '${activePoint.year} · Prices ${_formatPointPrice(activePoint.cpiIndex)}${activePoint.wageIndex != null ? ' · Salary ${_formatPointPrice(activePoint.wageIndex!)}' : ''}'
                      : 'Prices vs. Avg Salary',
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: activePoint != null
                        ? theme.colorScheme.onSurface
                        : muted,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendDot(color: cpiLine, label: 'Prices', textColor: muted),
                  if (hasWageSeries) ...[
                    const SizedBox(width: 10),
                    _LegendDot(
                      color: _wageColor,
                      label: 'Salary',
                      textColor: muted,
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                key: const Key('interactive_chart'),
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _updateIndexFromDx(d.localPosition.dx, width),
                onTapUp: (_) => _clearActive(),
                onTapCancel: _clearActive,
                onHorizontalDragStart: (d) =>
                    _updateIndexFromDx(d.localPosition.dx, width),
                onHorizontalDragUpdate: (d) =>
                    _updateIndexFromDx(d.localPosition.dx, width),
                onHorizontalDragEnd: (_) => _clearActive(),
                onHorizontalDragCancel: _clearActive,
                onLongPressStart: (d) =>
                    _updateIndexFromDx(d.localPosition.dx, width),
                onLongPressMoveUpdate: (d) =>
                    _updateIndexFromDx(d.localPosition.dx, width),
                onLongPressEnd: (_) => _clearActive(),
                onLongPressCancel: _clearActive,
                child: RepaintBoundary(
                  child: SizedBox(
                    height: 108,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _SparklinePainter(
                        points: points,
                        activeIndex: _activeIndex,
                        cpiColor: cpiLine,
                        wageColor: _wageColor,
                        gridColor: theme.colorScheme.outlineVariant,
                        tooltipBg: isDark
                            ? const Color(0xFF1E322B)
                            : const Color(0xFF0C4A37),
                        guideColor: muted.withValues(alpha: 0.55),
                        formatPrice: _formatPointPrice,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${points.first.year}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                '${points.last.year}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.textColor,
  });

  final Color color;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: textColor,
              ),
        ),
      ],
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.points,
    required this.activeIndex,
    required this.cpiColor,
    required this.wageColor,
    required this.gridColor,
    required this.tooltipBg,
    required this.guideColor,
    required this.formatPrice,
  });

  final List<TrendPoint> points;
  final int? activeIndex;
  final Color cpiColor;
  final Color wageColor;
  final Color gridColor;
  final Color tooltipBg;
  final Color guideColor;
  final String Function(double indexValue) formatPrice;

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

    const topPad = 26.0;
    const bottomPad = 6.0;
    final chartHeight = size.height - topPad - bottomPad;
    double xFor(int i) => (i / (points.length - 1)) * size.width;
    double yFor(double val) {
      final norm = (val - minVal) / (maxVal - minVal);
      return topPad + chartHeight * (1.0 - norm);
    }

    // Subtle horizontal gridlines
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.0;
    for (int i = 0; i <= 2; i++) {
      final y = topPad + (chartHeight * i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // CPI area fill + line
    final cpiPath = Path();
    final cpiFill = Path();
    for (int i = 0; i < points.length; i++) {
      final x = xFor(i);
      final y = yFor(points[i].cpiIndex);
      if (i == 0) {
        cpiPath.moveTo(x, y);
        cpiFill.moveTo(x, topPad + chartHeight);
        cpiFill.lineTo(x, y);
      } else {
        cpiPath.lineTo(x, y);
        cpiFill.lineTo(x, y);
      }
    }
    cpiFill.lineTo(size.width, topPad + chartHeight);
    cpiFill.close();

    canvas.drawPath(
      cpiFill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            cpiColor.withValues(alpha: 0.18),
            cpiColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, chartHeight)),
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

    // Wage line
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

    if (activeIndex != null && activeIndex! >= 0 && activeIndex! < points.length) {
      final idx = activeIndex!;
      final pt = points[idx];
      final ax = xFor(idx);
      final ayCpi = yFor(pt.cpiIndex);

      canvas.drawLine(
        Offset(ax, topPad - 4),
        Offset(ax, topPad + chartHeight),
        Paint()
          ..color = guideColor
          ..strokeWidth = 1.2,
      );

      canvas.drawCircle(Offset(ax, ayCpi), 5.0, Paint()..color = cpiColor);
      canvas.drawCircle(
        Offset(ax, ayCpi),
        2.2,
        Paint()..color = Colors.white,
      );

      if (pt.wageIndex != null) {
        final ayWage = yFor(pt.wageIndex!);
        canvas.drawCircle(Offset(ax, ayWage), 5.0, Paint()..color = wageColor);
        canvas.drawCircle(
          Offset(ax, ayWage),
          2.2,
          Paint()..color = Colors.white,
        );
      }

      // Rich floating tooltip showing Year + CPI price + Salary eq.
      final label = pt.wageIndex != null
          ? '${pt.year} · ${formatPrice(pt.cpiIndex)} / ${formatPrice(pt.wageIndex!)}'
          : '${pt.year} · ${formatPrice(pt.cpiIndex)}';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      const hPad = 9.0;
      const vBoxPad = 4.0;
      final boxW = tp.width + hPad * 2;
      final boxH = tp.height + vBoxPad * 2;
      final boxX =
          (ax - boxW / 2).clamp(0.0, math.max(0.0, size.width - boxW)).toDouble();
      const boxY = 0.0;

      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(boxX, boxY, boxW, boxH),
        const Radius.circular(8),
      );
      canvas.drawRRect(rrect, Paint()..color = tooltipBg);
      tp.paint(canvas, Offset(boxX + hPad, boxY + vBoxPad));
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.activeIndex != activeIndex ||
        oldDelegate.cpiColor != cpiColor ||
        oldDelegate.wageColor != wageColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.tooltipBg != tooltipBg ||
        oldDelegate.guideColor != guideColor;
  }
}
