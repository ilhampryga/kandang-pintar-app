import 'package:flutter/material.dart';
import 'app_colors.dart';

class LineChartCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color lineColor;
  final List<double> data;
  final List<String> labels;
  final String? statTerbaru;
  final String? statMin;
  final String? statMax;
  final String yUnit;
  final double? minThreshold;
  /// Batas atas (garis putus-putus oranye)
  final double? maxThreshold;

  final double? staticMinY;
  final double? staticMaxY;
  
  final String labelTerbaru;
  final String labelMin;
  final String labelMax;

  const LineChartCard({
    super.key,
    required this.title,
    required this.icon,
    required this.lineColor,
    required this.data,
    this.labels = const [],
    this.statTerbaru,
    this.statMin,
    this.statMax,
    this.yUnit = '',
    this.minThreshold,
    this.maxThreshold,
    this.staticMinY,
    this.staticMaxY,
    this.labelTerbaru = 'Terbaru',
    this.labelMin = 'Min',
    this.labelMax = 'Max',
  });

  @override
  State<LineChartCard> createState() => _LineChartCardState();
}

class _LineChartCardState extends State<LineChartCard> {
  int? _sel;

  int? _hitTest(Offset pos, double w) {
    if (widget.data.length < 2) return null;
    const lp = _LineChartPainter.lp;
    const rp = _LineChartPainter.rp;
    final cw = w - lp - rp;
    final dx = (pos.dx - lp).clamp(0.0, cw);
    return (dx / (cw / (widget.data.length - 1)))
        .round()
        .clamp(0, widget.data.length - 1);
  }

  void _onTouch(Offset pos, double w) {
    setState(() => _sel = _hitTest(pos, w));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Row(
              children: [
                Icon(widget.icon, size: 18, color: widget.lineColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(widget.title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                ),
              ],
            ),
          ),

          // ── Stats row ──
          if (widget.statTerbaru != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _Stat(widget.labelTerbaru, widget.statTerbaru!, AppColors.textPrimary),
                  _Stat(widget.labelMin, widget.statMin ?? '-', const Color(0xFF1976D2)),
                  _Stat(widget.labelMax, widget.statMax ?? '-', AppColors.statusWarning),
                ],
              ),
            ),

          // ── Chart (tooltip rendered inside canvas) ──
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 8, 12),
            child: LayoutBuilder(builder: (ctx, con) {
              final w = con.maxWidth;
              return MouseRegion(
                cursor: SystemMouseCursors.precise,
                onHover: (e) => _onTouch(e.localPosition, w),
                onExit: (_) => setState(() => _sel = null),
                child: GestureDetector(
                  onTapDown: (d) => _onTouch(d.localPosition, w),
                  onPanUpdate: (d) => _onTouch(d.localPosition, w),
                  onTapUp: (_) => setState(() => _sel = null),
                  child: SizedBox(
                    height: 170,
                    child: CustomPaint(
                      painter: _LineChartPainter(
                        data: widget.data,
                        labels: widget.labels,
                        lineColor: widget.lineColor,
                        selectedIndex: _sel,
                        yUnit: widget.yUnit,
                        minThreshold: widget.minThreshold,
                        maxThreshold: widget.maxThreshold,
                        staticMinY: widget.staticMinY,
                        staticMaxY: widget.staticMaxY,
                      ),
                      size: Size(w, 170),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(label,
              style:
                  TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color)),
        ],
      );
}

// ─── Painter ──────────────────────────────────────────────────────────────────

class _LineChartPainter extends CustomPainter {
  final List<double> data;
  final List<String> labels;
  final Color lineColor;
  final int? selectedIndex;
  final String yUnit;
  final double? minThreshold;
  final double? maxThreshold;
  final double? staticMinY;
  final double? staticMaxY;

  static const double lp = 44; // left padding for Y-axis
  static const double rp = 8;
  static const double bp = 22; // bottom padding for X-axis
  static const double tp = 6;

  // Tooltip dimensions
  static const double _tipPadH = 10;
  static const double _tipPadV = 6;
  static const double _tipRadius = 7;

  // Threshold line colors
  static const _minColor = Color(0xFF1565C0); // biru
  static const _maxColor = Color(0xFFE65100); // oranye

  const _LineChartPainter({
    required this.data,
    required this.labels,
    required this.lineColor,
    required this.selectedIndex,
    required this.yUnit,
    this.minThreshold,
    this.maxThreshold,
    this.staticMinY,
    this.staticMaxY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final chartR = Rect.fromLTRB(lp, tp, size.width - rp, size.height - bp);

    // Pastikan rentang Y selalu mencakup nilai threshold agar garis batas selalu terlihat
    double minV = staticMinY ?? data.reduce((a, b) => a < b ? a : b);
    double maxV = staticMaxY ?? data.reduce((a, b) => a > b ? a : b);
    if (staticMinY == null && minThreshold != null && minThreshold! < minV) minV = minThreshold!;
    if (staticMaxY == null && maxThreshold != null && maxThreshold! > maxV) maxV = maxThreshold!;

    final range = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    final padded = range * 0.10; // sedikit padding atas-bawah

    double toY(double v) => chartR.bottom -
        ((v - minV + padded) / (range + padded * 2)) * chartR.height;
    double toX(int i) => data.length == 1
        ? chartR.center.dx
        : chartR.left + (i / (data.length - 1)) * chartR.width;

    final pts = List.generate(data.length, (i) => Offset(toX(i), toY(data[i])));

    // Background
    canvas.drawRRect(
      RRect.fromRectAndRadius(chartR, const Radius.circular(10)),
      Paint()..color = const Color(0xFFF5F3EF),
    );

    // Y grid lines + labels
    _drawYAxis(canvas, size, chartR, minV, maxV);

    // X labels
    _drawXAxis(canvas, size, chartR);

    // Threshold dashed lines (drawn before the data so they're behind)
    if (minThreshold != null) {
      _drawThresholdLine(
        canvas, chartR, toY(minThreshold!),
        color: _minColor,
        label: '${minThreshold!.toStringAsFixed(minThreshold! % 1 == 0 ? 0 : 1)} $yUnit'.trim(),
        alignTop: false,
      );
    }
    if (maxThreshold != null) {
      _drawThresholdLine(
        canvas, chartR, toY(maxThreshold!),
        color: _maxColor,
        label: '${maxThreshold!.toStringAsFixed(maxThreshold! % 1 == 0 ? 0 : 1)} $yUnit'.trim(),
        alignTop: true,
      );
    }

    // Area
    if (pts.length > 1) {
      final ap = _buildSmoothPath(pts)
        ..lineTo(pts.last.dx, chartR.bottom)
        ..lineTo(pts.first.dx, chartR.bottom)
        ..close();
      canvas.drawPath(
        ap,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.2),
              lineColor.withValues(alpha: 0.02),
            ],
          ).createShader(chartR)
          ..style = PaintingStyle.fill,
      );
    }

    // Line
    if (pts.length > 1) {
      canvas.drawPath(
        _buildSmoothPath(pts),
        Paint()
          ..color = lineColor
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Dots
    for (int i = 0; i < pts.length; i++) {
      final isSelected = selectedIndex == i;
      canvas.drawCircle(pts[i], isSelected ? 6 : 4,
          Paint()..color = Colors.white);
      canvas.drawCircle(pts[i], isSelected ? 4.5 : 3,
          Paint()..color = lineColor);
    }

    // ── Selected vertical line + in-chart tooltip ──
    if (selectedIndex != null && selectedIndex! < pts.length) {
      final selPt = pts[selectedIndex!];

      // Vertical crosshair line
      canvas.drawLine(
        Offset(selPt.dx, chartR.top),
        Offset(selPt.dx, chartR.bottom),
        Paint()
          ..color = lineColor.withValues(alpha: 0.35)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );

      // Build tooltip text
      final valueStr =
          '${data[selectedIndex!].toStringAsFixed(1)} $yUnit'.trim();
      final labelStr = selectedIndex! < labels.length
          ? labels[selectedIndex!]
          : '';

      _drawTooltip(canvas, size, chartR, selPt, valueStr, labelStr);
    }
  }

  void _drawTooltip(
    Canvas canvas,
    Size size,
    Rect chartR,
    Offset anchor,
    String valueStr,
    String labelStr,
  ) {
    // Measure text
    final valTP = TextPainter(
      text: TextSpan(
        text: valueStr,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final lblTP = labelStr.isNotEmpty
        ? (TextPainter(
            text: TextSpan(
              text: labelStr,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                color: Colors.white70,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout())
        : null;

    final contentW = (lblTP != null
            ? (valTP.width > lblTP.width ? valTP.width : lblTP.width)
            : valTP.width) +
        _tipPadH * 2;
    final contentH = valTP.height +
        (lblTP != null ? lblTP.height + 2 : 0) +
        _tipPadV * 2;

    // Arrow size
    const arrowH = 6.0;
    const arrowW = 8.0;

    // Position tooltip centered above the anchor point
    double tipLeft = anchor.dx - contentW / 2;
    double tipTop = anchor.dy - contentH - arrowH - 6;

    // Clamp horizontally within chart bounds
    tipLeft = tipLeft.clamp(chartR.left, chartR.right - contentW);

    // If not enough space above, show below
    bool below = false;
    if (tipTop < chartR.top + 4) {
      tipTop = anchor.dy + arrowH + 6;
      below = true;
    }

    final boxRect = Rect.fromLTWH(tipLeft, tipTop, contentW, contentH);

    // Shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          boxRect.translate(0, 2), Radius.circular(_tipRadius)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Box background
    canvas.drawRRect(
      RRect.fromRectAndRadius(boxRect, Radius.circular(_tipRadius)),
      Paint()..color = lineColor,
    );

    // Arrow
    final arrowPath = Path();
    final arrowCx = anchor.dx.clamp(
        tipLeft + arrowW, tipLeft + contentW - arrowW);

    if (!below) {
      // Arrow pointing down
      arrowPath
        ..moveTo(arrowCx - arrowW / 2, boxRect.bottom)
        ..lineTo(arrowCx + arrowW / 2, boxRect.bottom)
        ..lineTo(arrowCx, boxRect.bottom + arrowH)
        ..close();
    } else {
      // Arrow pointing up
      arrowPath
        ..moveTo(arrowCx - arrowW / 2, boxRect.top)
        ..lineTo(arrowCx + arrowW / 2, boxRect.top)
        ..lineTo(arrowCx, boxRect.top - arrowH)
        ..close();
    }
    canvas.drawPath(arrowPath, Paint()..color = lineColor);

    // Draw texts
    double textY = tipTop + _tipPadV;

    if (lblTP != null) {
      lblTP.paint(
          canvas,
          Offset(
              tipLeft + (contentW - lblTP.width) / 2,
              textY));
      textY += lblTP.height + 2;
    }

    valTP.paint(
        canvas,
        Offset(
            tipLeft + (contentW - valTP.width) / 2,
            textY));
  }

  // ── Threshold dashed line ──────────────────────────────────────────────
  void _drawThresholdLine(
    Canvas canvas,
    Rect chartR,
    double y, {
    required Color color,
    required String label,
    required bool alignTop, // true = label di atas garis, false = di bawah
  }) {
    // Clamp: jangan gambar di luar area chart
    if (y < chartR.top || y > chartR.bottom) return;

    final paint = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    // Gambar garis putus-putus
    const dashW = 5.0;
    const gapW  = 4.0;
    double x = chartR.left;
    while (x < chartR.right) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dashW).clamp(chartR.left, chartR.right), y),
        paint,
      );
      x += dashW + gapW;
    }

    // Label kecil di ujung kanan
    final tp2 = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 48);

    final labelY = alignTop
        ? y - tp2.height - 1
        : y + 1;

    // Background putih kecil agar label terbaca
    final bgRect = Rect.fromLTWH(
      chartR.right - tp2.width - 4,
      labelY - 1,
      tp2.width + 4,
      tp2.height + 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(3)),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    tp2.paint(canvas, Offset(chartR.right - tp2.width - 2, labelY));
  }

  Path _buildSmoothPath(List<Offset> pts) {
    final p = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (int i = 1; i < pts.length; i++) {
      final cpX = (pts[i - 1].dx + pts[i].dx) / 2;
      p.cubicTo(cpX, pts[i - 1].dy, cpX, pts[i].dy, pts[i].dx, pts[i].dy);
    }
    return p;
  }

  void _drawYAxis(Canvas canvas, Size size, Rect chartR, double minV, double maxV) {
    const steps = 3;
    final range = maxV - minV == 0 ? 1.0 : maxV - minV;
    for (int i = 0; i <= steps; i++) {
      final frac = i / steps;
      final val = minV + frac * range;
      final y = chartR.bottom - frac * chartR.height;

      // Grid line
      if (i > 0 && i < steps) {
        canvas.drawLine(
          Offset(chartR.left, y),
          Offset(chartR.right, y),
          Paint()
            ..color = Colors.grey.withValues(alpha: 0.15)
            ..strokeWidth = 1,
        );
      }

      // Y label
      final tp2 = TextPainter(
        text: TextSpan(
          text: val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1),
          style: TextStyle(
              fontSize: 9,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: lp - 4);
      tp2.paint(canvas, Offset(lp - tp2.width - 4, y - tp2.height / 2));
    }
  }

  void _drawXAxis(Canvas canvas, Size size, Rect chartR) {
    if (labels.isEmpty || data.isEmpty) return;
    final count = data.length;
    // Show at most 4 labels
    final step = (count / 4).ceil().clamp(1, count);
    for (int i = 0; i < count; i += step) {
      if (i >= labels.length) break;
      final x = chartR.left + (i / (count - 1).clamp(1, count)) * chartR.width;
      final tp2 = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
              fontSize: 8.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 40);
      tp2.paint(canvas,
          Offset(x - tp2.width / 2, chartR.bottom + 4));
    }
    // Always show last label
    if (count > 1 && labels.length == count) {
      final x = chartR.right;
      final tp2 = TextPainter(
        text: TextSpan(
          text: labels.last,
          style: TextStyle(
              fontSize: 8.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 40);
      tp2.paint(canvas, Offset(x - tp2.width, chartR.bottom + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) =>
      old.data != data ||
      old.lineColor != lineColor ||
      old.selectedIndex != selectedIndex ||
      old.labels != labels ||
      old.minThreshold != minThreshold ||
      old.maxThreshold != maxThreshold ||
      old.staticMinY != staticMinY ||
      old.staticMaxY != staticMaxY;
}
