import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class BreakdownDonutChart extends StatelessWidget {
  const BreakdownDonutChart({
    super.key,
    required this.primaryRatio,
    required this.primaryColor,
    required this.secondaryColor,
    required this.centerTitle,
    required this.centerValue,
    this.size = 136,
    this.strokeWidth = 16,
  });

  final double primaryRatio;
  final Color primaryColor;
  final Color secondaryColor;
  final String centerTitle;
  final String centerValue;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(
          primaryRatio: primaryRatio.clamp(0.0, 1.0),
          primaryColor: primaryColor,
          secondaryColor: secondaryColor,
          strokeWidth: strokeWidth,
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(strokeWidth + 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  centerTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, color: muted),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    centerValue,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.primaryRatio,
    required this.primaryColor,
    required this.secondaryColor,
    required this.strokeWidth,
  });

  final double primaryRatio;
  final Color primaryColor;
  final Color secondaryColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final secondaryPaint = Paint()
      ..color = secondaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final primaryPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    const startAngle = -math.pi / 2;
    final primarySweep = 2 * math.pi * primaryRatio;

    canvas.drawArc(rect, startAngle, 2 * math.pi, false, secondaryPaint);
    if (primaryRatio > 0) {
      canvas.drawArc(rect, startAngle, primarySweep, false, primaryPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.primaryRatio != primaryRatio ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class GrowthBarData {
  const GrowthBarData({
    required this.label,
    required this.baseValue,
    required this.interestValue,
  });

  final String label;
  final double baseValue;
  final double interestValue;
}

class StackedGrowthChart extends StatelessWidget {
  const StackedGrowthChart({
    super.key,
    required this.bars,
    required this.baseColor,
    required this.interestColor,
    this.height = 148,
  });

  final List<GrowthBarData> bars;
  final Color baseColor;
  final Color interestColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) return SizedBox(height: height);
    final maxTotal = bars
        .map((b) => b.baseValue + b.interestValue)
        .fold<double>(0, math.max);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final divider = Theme.of(context).dividerColor.withValues(alpha: 0.35);

    return SizedBox(
      height: height,
      child: Column(
        children: [
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _StackedBarPainter(
                bars: bars,
                maxTotal: maxTotal <= 0 ? 1 : maxTotal,
                baseColor: baseColor,
                interestColor: interestColor,
                gridColor: divider,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: bars
                .map(
                  (b) => Expanded(
                    child: Text(
                      b.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: muted),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _StackedBarPainter extends CustomPainter {
  _StackedBarPainter({
    required this.bars,
    required this.maxTotal,
    required this.baseColor,
    required this.interestColor,
    required this.gridColor,
  });

  final List<GrowthBarData> bars;
  final double maxTotal;
  final Color baseColor;
  final Color interestColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final y = size.height * (i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / bars.length;
    final barWidth = math.min(28.0, slotWidth * 0.52);

    final basePaint = Paint()..color = baseColor;
    final interestPaint = Paint()..color = interestColor;

    for (int i = 0; i < bars.length; i++) {
      final bar = bars[i];
      final total = bar.baseValue + bar.interestValue;
      final totalH = (total / maxTotal) * (size.height - 6);
      final baseH = (bar.baseValue / maxTotal) * (size.height - 6);
      final interestH = math.max(0.0, totalH - baseH);
      final x = (i * slotWidth) + (slotWidth - barWidth) / 2;

      if (baseH > 0) {
        final baseRect = RRect.fromRectAndCorners(
          Rect.fromLTWH(x, size.height - baseH, barWidth, baseH),
          topLeft: interestH > 1 ? Radius.zero : const Radius.circular(6),
          topRight: interestH > 1 ? Radius.zero : const Radius.circular(6),
          bottomLeft: const Radius.circular(4),
          bottomRight: const Radius.circular(4),
        );
        canvas.drawRRect(baseRect, basePaint);
      }

      if (interestH > 0) {
        final interestRect = RRect.fromRectAndCorners(
          Rect.fromLTWH(x, size.height - baseH - interestH, barWidth, interestH),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        );
        canvas.drawRRect(interestRect, interestPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StackedBarPainter oldDelegate) {
    return oldDelegate.bars != bars ||
        oldDelegate.maxTotal != maxTotal ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.interestColor != interestColor;
  }
}
