import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class ChartPoint {
  final String label;
  final double value;
  const ChartPoint(this.label, this.value);
}

/// Interactive line chart: tap or drag to inspect a point.
class LineChartView extends StatefulWidget {
  const LineChartView({super.key, required this.points, this.maxY, this.height = 180, this.valueSuffix = ''});
  final List<ChartPoint> points;
  final double? maxY;
  final double height;
  final String valueSuffix;

  @override
  State<LineChartView> createState() => _LineChartViewState();
}

class _LineChartViewState extends State<LineChartView> {
  int? _selected;

  void _pick(Offset local, double width) {
    if (widget.points.isEmpty) return;
    final n = widget.points.length;
    final step = n == 1 ? 0.0 : (width - 24) / (n - 1);
    final idx = n == 1 ? 0 : ((local.dx - 12) / step).round().clamp(0, n - 1);
    setState(() => _selected = idx);
  }

  @override
  Widget build(BuildContext context) {
    final pts = widget.points;
    final maxY = widget.maxY ?? (pts.isEmpty ? 1.0 : max(pts.map((p) => p.value).reduce(max), 1.0));
    final sel = _selected;
    return LayoutBuilder(builder: (context, c) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            sel == null || sel >= pts.length
                ? ' '
                : '${pts[sel].label}:  ${pts[sel].value.toStringAsFixed(pts[sel].value % 1 == 0 ? 0 : 1)}${widget.valueSuffix}',
            key: ValueKey(sel),
            style: const TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTapDown: (d) => _pick(d.localPosition, c.maxWidth),
          onHorizontalDragUpdate: (d) => _pick(d.localPosition, c.maxWidth),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              size: Size(c.maxWidth, widget.height),
              painter: _LinePainter(pts.map((p) => p.value).toList(), maxY, t, sel),
            ),
          ),
        ),
      ]);
    });
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.values, this.maxY, this.progress, this.selected);
  final List<double> values;
  final double maxY;
  final double progress;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (values.isEmpty) return;
    const pad = 12.0;
    final n = values.length;
    Offset at(int i) {
      final x = n == 1 ? size.width / 2 : pad + (size.width - 2 * pad) * i / (n - 1);
      final y = size.height - (values[i] / maxY).clamp(0, 1) * (size.height - 8) * progress - 4;
      return Offset(x, y);
    }

    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < n; i++) {
      final p0 = at(i - 1);
      final p1 = at(i);
      final mid = (p0.dx + p1.dx) / 2;
      path.cubicTo(mid, p0.dy, mid, p1.dy, p1.dx, p1.dy);
    }
    final fill = Path.from(path)
      ..lineTo(at(n - 1).dx, size.height)
      ..lineTo(at(0).dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          colors: [AppColors.purple.withValues(alpha: 0.45), AppColors.blue.withValues(alpha: 0.02)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = AppColors.primaryGradient.createShader(Offset.zero & size)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < n; i++) {
      final isSel = i == selected;
      canvas.drawCircle(at(i), isSel ? 7 : 3.5, Paint()..color = isSel ? AppColors.cyan : Colors.white);
    }
    if (selected != null && selected! < n) {
      final p = at(selected!);
      canvas.drawLine(Offset(p.dx, 0), Offset(p.dx, size.height),
          Paint()..color = AppColors.cyan.withValues(alpha: 0.35)..strokeWidth = 1);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values || old.progress != progress || old.selected != selected || old.maxY != maxY;
}

class BarItem {
  final String label;
  final double value; // 0..1
  final String trailing;
  final Color color;
  const BarItem(this.label, this.value, this.trailing, this.color);
}

/// Horizontal animated bars (e.g. accuracy per subject). Tap a bar to highlight it.
class BarListView extends StatefulWidget {
  const BarListView({super.key, required this.items});
  final List<BarItem> items;

  @override
  State<BarListView> createState() => _BarListViewState();
}

class _BarListViewState extends State<BarListView> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var i = 0; i < widget.items.length; i++)
        GestureDetector(
          onTap: () => setState(() => _selected = _selected == i ? null : i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: _selected == i ? Colors.white.withValues(alpha: 0.06) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(widget.items[i].label, overflow: TextOverflow.ellipsis)),
                Text(widget.items[i].trailing, style: TextStyle(color: widget.items[i].color, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: widget.items[i].value.clamp(0, 1)),
                duration: Duration(milliseconds: 600 + i * 80),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation(widget.items[i].color),
                  ),
                ),
              ),
            ]),
          ),
        ),
    ]);
  }
}

/// Simple vertical column chart for daily counts (admin dashboard).
class ColumnChartView extends StatelessWidget {
  const ColumnChartView({super.key, required this.points, this.height = 140});
  final List<ChartPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return SizedBox(height: height);
    final maxV = max(points.map((p) => p.value).reduce(max), 1.0);
    return SizedBox(
      height: height + 20,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final p in points)
          Expanded(
            child: Tooltip(
              message: '${p.label}: ${p.value.toInt()}',
              triggerMode: TooltipTriggerMode.tap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: p.value / maxV),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Container(
                      height: max(2, height * v),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.blue, AppColors.purple],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}
