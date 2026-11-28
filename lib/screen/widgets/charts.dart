import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';

/// Interactive charts drawn with plain widgets / CustomPaint (REQ-305).
/// Tapping a bar or point shows its exact value.

/// KPI ring (My KPI dashboard).
class KpiRing extends StatelessWidget {
  final int value;
  final int goal;
  final double size;

  const KpiRing({super.key, required this.value, required this.goal, this.size = 96});

  @override
  Widget build(BuildContext context) {
    final pct = goal <= 0 ? 1.0 : (value / goal).clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: pct,
              strokeWidth: 9,
              backgroundColor: AppColors.surface2,
              color: AppColors.accent,
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$value', style: TextStyle(fontSize: size * 0.28, fontWeight: FontWeight.bold)),
              Text('of $goal pts', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Horizontal bars, e.g. KPI by faculty or points by category.
class HBarChart extends StatefulWidget {
  final List<KpiSlice> data;

  /// Optional maximum (e.g. 100 for percentages).
  final double? maxValue;

  /// Optional vertical threshold marker (same unit as values).
  final double? threshold;
  final String unit;
  final Color Function(KpiSlice)? colorOf;

  const HBarChart({super.key, required this.data, this.maxValue, this.threshold, this.unit = '', this.colorOf});

  @override
  State<HBarChart> createState() => _HBarChartState();
}

class _HBarChartState extends State<HBarChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    if (data.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('No data yet', style: TextStyle(color: AppColors.muted)),
      );
    }
    final maxV = widget.maxValue ?? data.map((d) => d.value).fold<double>(0, math.max);
    final scale = maxV <= 0 ? 1.0 : maxV;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < data.length; i++)
          InkWell(
            onTap: () => setState(() => _selected = _selected == i ? null : i),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 76,
                    child: Text(data[i].label,
                        overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ),
                  Expanded(
                    child: LayoutBuilder(builder: (context, c) {
                      final w = c.maxWidth;
                      final frac = (data[i].value / scale).clamp(0.0, 1.0).toDouble();
                      final color = widget.colorOf?.call(data[i]) ?? AppColors.primary;
                      return SizedBox(
                        height: 16,
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                  color: AppColors.surface2, borderRadius: BorderRadius.circular(4)),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              width: w * frac,
                              decoration: BoxDecoration(
                                color: _selected == null || _selected == i ? color : color.withOpacity(0.4),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            if (widget.threshold != null)
                              Positioned(
                                left: (w * (widget.threshold! / scale).clamp(0.0, 1.0).toDouble()) - 1,
                                top: 0,
                                bottom: 0,
                                child: Container(width: 2, color: AppColors.accent),
                              ),
                          ],
                        ),
                      );
                    }),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 48,
                    child: Text('${_fmt(data[i].value)}${widget.unit}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: _selected == i ? FontWeight.bold : FontWeight.normal)),
                  ),
                ],
              ),
            ),
          ),
        if (_selected != null && data[_selected!].detail != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(data[_selected!].detail!, style: const TextStyle(fontSize: 12, color: AppColors.accent)),
          ),
      ],
    );
  }
}

/// Vertical columns, e.g. monthly revenue.
class ColumnChart extends StatefulWidget {
  final List<KpiSlice> data;
  final String Function(double) format;
  final double height;

  const ColumnChart({super.key, required this.data, required this.format, this.height = 140});

  @override
  State<ColumnChart> createState() => _ColumnChartState();
}

class _ColumnChartState extends State<ColumnChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    if (data.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('No progress logged yet', style: TextStyle(color: AppColors.muted)),
      );
    }
    final maxV = data.map((d) => d.value).fold<double>(0, math.max);
    final selected = _selected ?? data.length - 1;
    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < data.length; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selected = i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(widget.format(data[i].value),
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: i == selected ? FontWeight.bold : FontWeight.normal)),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          width: 22,
                          height: maxV <= 0 ? 2.0 : math.max(2.0, (widget.height - 36) * data[i].value / maxV),
                          decoration: BoxDecoration(
                            color: i == selected ? AppColors.accent : AppColors.primary,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(data[i].label, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (data[selected].detail != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(data[selected].detail!, style: const TextStyle(fontSize: 12, color: AppColors.accent)),
          ),
      ],
    );
  }
}

/// Line chart for monthly trends.
class TrendChart extends StatefulWidget {
  final List<KpiSlice> data;
  final double height;
  final String unit;

  const TrendChart({super.key, required this.data, this.height = 150, this.unit = ' pts'});

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    if (data.isEmpty) return const SizedBox.shrink();
    final selected = _selected ?? data.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${data[selected].detail ?? data[selected].label}: ${_fmt(data[selected].value)}${widget.unit}',
            style: const TextStyle(fontSize: 12, color: AppColors.accent)),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, c) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) {
              if (data.length < 2) return;
              final step = c.maxWidth / (data.length - 1);
              setState(() => _selected = (d.localPosition.dx / step).round().clamp(0, data.length - 1));
            },
            child: CustomPaint(
              size: Size(c.maxWidth, widget.height),
              painter: _TrendPainter(data.map((d) => d.value).toList(), selected),
            ),
          );
        }),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [for (final d in data) Text(d.label, style: const TextStyle(fontSize: 10, color: AppColors.muted))],
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> values;
  final int selected;

  _TrendPainter(this.values, this.selected);

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = values.fold<double>(0, math.max);
    final top = maxV <= 0 ? 1.0 : maxV;
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (values.isEmpty) return;
    Offset pt(int i) {
      final x = values.length == 1 ? size.width / 2 : size.width * i / (values.length - 1);
      final y = size.height - (values[i] / top) * (size.height - 10) - 5;
      return Offset(x, y);
    }

    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(pt(i).dx, pt(i).dy);
    }
    final fill = Path.from(path)
      ..lineTo(pt(values.length - 1).dx, size.height)
      ..lineTo(pt(0).dx, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = AppColors.primary.withOpacity(0.12));
    canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.primary
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke);
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(pt(i), i == selected ? 6 : 3.5, Paint()..color = i == selected ? AppColors.accent : AppColors.primary);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) => old.values != values || old.selected != selected;
}

String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
